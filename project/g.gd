extends Node
# Game state for the whole port (autoload "G"). One dictionary `s` is saved; `fight` carries parameters into the combat scene.
const CROPS := {
	"turnip": {"days": 2, "sell": 18, "seed": 6, "col": Color("e8e0f0"), "se": [0, 2, 3]},
	"potato": {"days": 3, "sell": 28, "seed": 10, "col": Color("c8a060"), "se": [0, 2]},
	"glowcap": {"days": 3, "sell": 30, "seed": 12, "col": Color("60e0c0"), "se": [0, 1, 2, 3], "rg": true},
	"ember": {"days": 4, "sell": 45, "seed": 18, "col": Color("ff7a3a"), "se": [0, 1, 2], "rg": true},
	"pumpkin": {"days": 5, "sell": 60, "seed": 22, "col": Color("e8781a"), "se": [1, 2], "giant": true},
	"carrot": {"days": 2, "sell": 24, "seed": 8, "col": Color("f08a30"), "se": [0, 2]},
	"wheat": {"days": 3, "sell": 26, "seed": 9, "col": Color("e0c860"), "se": [1, 2]},
	"cucumber": {"days": 3, "sell": 36, "seed": 14, "col": Color("78c050"), "se": [0, 1]},
	"sunflower": {"days": 4, "sell": 50, "seed": 18, "col": Color("f0d030"), "se": [1, 2]},
	"chili": {"days": 4, "sell": 55, "seed": 20, "col": Color("d83020"), "se": [1], "rg": true},
	"cauliflower": {"days": 5, "sell": 85, "seed": 28, "col": Color("f0f0e0"), "se": [0], "giant": true},
	"grapes": {"days": 5, "sell": 95, "seed": 32, "col": Color("8858c0"), "se": [1, 2], "rg": true},
	"pineapple": {"days": 6, "sell": 130, "seed": 45, "col": Color("f0b830"), "se": [1]},
}
const CROP_ORDER := ["turnip", "potato", "glowcap", "ember", "pumpkin", "carrot", "wheat", "cucumber", "sunflower", "chili", "cauliflower", "grapes", "pineapple"]
const SEL_ORDER := ["turnip", "potato", "glowcap", "ember", "pumpkin", "carrot", "wheat", "cucumber", "sunflower", "chili", "cauliflower", "grapes", "pineapple", "scarecrow", "sprinkler", "fert_basic", "fert_quality", "fert_deluxe", "fert_retain"]

# Fertilizers: applied to tilled soil before planting. One per plot.
const FERTILIZERS := {
	"fert_basic": {"n": "Basic Fertilizer", "cost": 20, "qboost": 0.02, "desc": "Slightly improves crop quality chance."},
	"fert_quality": {"n": "Quality Fertilizer", "cost": 50, "qboost": 0.05, "desc": "Improves crop quality chance."},
	"fert_deluxe": {"n": "Deluxe Fertilizer", "cost": 120, "qboost": 0.10, "desc": "Greatly improves crop quality chance."},
	"fert_retain": {"n": "Retaining Fertilizer", "cost": 80, "qboost": 0.0, "retain": true, "desc": "Keeps soil watered overnight."}}

# The player's own quickbar/bag slot order: starts as SEL_ORDER but the player can drag-swap
# two slots (world.gd's quickbar), and that order is saved per-game. Self-heals if a save
# predates this feature or SEL_ORDER's length ever changes.
func sel_order() -> Array:
	if typeof(s.get("sel_order")) != TYPE_ARRAY or s.sel_order.size() != SEL_ORDER.size():
		s.sel_order = SEL_ORDER.duplicate()
	return s.sel_order

func sel_swap(a: int, b: int) -> void:
	var o: Array = sel_order()
	if a < 0 or b < 0 or a >= o.size() or b >= o.size() or a == b: return
	var t: String = o[a]; o[a] = o[b]; o[b] = t

# Scarecrows keep crows off nearby crops (6 plots); crows raid at night and eat young and ripe crops alike
const SCARE_COST := 100
const SCARE_RANGE := 6

var crows_enabled := true

func crow_raid(news: Array, force: bool = false) -> int:
	if not crows_enabled and not force: return 0
	var planted: Array = []
	var guards: Array = []
	for k in s.plots:
		var p: Dictionary = s.plots[k]
		var xy: PackedStringArray = String(k).split(",")
		if p.get("sc", false): guards.append(Vector2i(int(xy[0]), int(xy[1])))
		elif p.crop != "": planted.append(k)
	if planted.is_empty(): return 0
	var r := RandomNumberGenerator.new(); r.seed = int(s.day) * 977 + 13
	if not force and r.randf() > 0.4: return 0
	# a cat at heel sits out in the field all night; some nights nothing gets in at all
	var mouser: float = pet_power() if pet_perk_is("kitten") else 0.0
	if mouser > 0.0 and not force and r.randf() < 0.25 + 0.45 * mouser:
		news.append("%s spent the night in the field. Not a feather out of place." % String(pets()[pet_active()].name))
		return 0
	var lost := 0
	var n: int = maxi(1, planted.size() / 10)
	if mouser > 0.0: n = maxi(1, int(round(float(n) * (1.0 - 0.5 * mouser))))
	for i in n:
		var k: String = planted[r.randi() % planted.size()]
		var xy2: PackedStringArray = k.split(",")
		var c := Vector2i(int(xy2[0]), int(xy2[1]))
		var safe := false
		for g in guards:
			if maxi(absi(g.x - c.x), absi(g.y - c.y)) <= SCARE_RANGE: safe = true
		var pp: Dictionary = s.plots[k]
		if not safe and pp.crop != "": pp.crop = ""; pp.age = 0; lost += 1
	if lost > 0: stat_add("crows", lost); news.append("Crows raided the field: %d crops lost. A scarecrow would keep them off." % lost)
	elif not guards.is_empty(): news.append("Your scarecrow chased the crows away.")
	return lost

# Geodes drop from broken rocks; Brann cracks them for 25g. The finds go to the museum.
const RELIC_ORDER := ["ancient_coin", "amber_shard", "glass_orb", "fossil_antler", "old_relic", "ember_crystal", "blight_gem", "clay_idol"]
const RELIC_ICON := {"ancient_coin": "g_m_gold", "amber_shard": "g_m_sap", "glass_orb": "g_m_glass", "fossil_antler": "g_m_antler", "old_relic": "g_m_relic", "ember_crystal": "g_m_ember", "blight_gem": "g_m_blight", "clay_idol": "g_m_clay"}
const GEODE_COST := 25

func museum() -> Dictionary:
	if not s.has("museum"): s.museum = {}
	return s.museum

func geode_crack() -> String:
	if crops_of("geode") <= 0: return "No geodes. Break rocks around the farm to find them."
	if int(s.gold) < GEODE_COST: return "Cracking costs %dg." % GEODE_COST
	s.gold -= GEODE_COST; inv_take("crops", "geode")
	var r := RandomNumberGenerator.new(); r.randomize()
	var pool: Array = []
	for k in RELIC_ORDER:
		if not museum().has(k) and crops_of(k) == 0: pool.append(k)
	if pool.is_empty() or r.randf() < 0.25 - 0.12 * luck(): pool = RELIC_ORDER.duplicate()
	var got: String = pool[r.randi() % pool.size()]
	inv_add("crops", got)
	return "Cracked open: %s! The museum would love it." % item_name(got)

func museum_donate(id: String) -> String:
	if not RELIC_ICON.has(id): return "The museum only wants finds from geodes."
	if museum().has(id): return "The museum already displays that."
	if not inv_take("crops", id): return "You do not have one."
	museum()[id] = true; stat_add("donated")
	var n: int = museum().size()
	var out := "%s now stands in the museum. (%d/8)" % [item_name(id), n]
	if n == 4 and not flag_get("mus4"): s.flags["mus4"] = true; s.gold += 400; out += " The curator pays a 400g thank-you."
	if n == 8 and not flag_get("mus8"): s.flags["mus8"] = true; s.gold += 1200; out += " The collection is complete! +1200g."
	return out


# ---- the Curator's bundles: hand over one of each listed item (any quality) to finish a bundle
const BUNDLE_ORDER := ["farm", "rare", "pond", "sea", "forage", "pots"]
const BUNDLES := {
	"farm": {"n": "Farmer's Bundle", "gold": 250, "need": ["turnip", "potato", "carrot", "wheat", "cucumber"]},
	"rare": {"n": "Rare Harvest Bundle", "gold": 500, "need": ["pumpkin", "glowcap", "ember", "grapes", "pineapple"]},
	"pond": {"n": "Angler's Bundle", "gold": 300, "need": ["carp", "perch", "trout", "pike", "bass"]},
	"sea": {"n": "Sea Bundle", "gold": 400, "need": ["sardine", "herring", "mackerel", "squid", "seabass"]},
	"forage": {"n": "Forager's Bundle", "gold": 300, "need": ["leek", "spiceberry", "mushroom", "winterroot", "dandelion"]},
	"pots": {"n": "Potter's Bundle", "gold": 350, "need": ["crayfish", "crab", "lobster", "eel", "tuna"]},
}
const BUNDLE_ALL_GOLD := 2500

func bundle_got(bid: String) -> Array:
	return s.get("bundles", {}).get(bid, [])

func bundle_done(bid: String) -> bool:
	return bundle_got(bid).size() >= (BUNDLES[bid].need as Array).size()

func bundles_done() -> int:
	var n := 0
	for b in BUNDLE_ORDER:
		if bundle_done(b): n += 1
	return n

func bundle_give(bid: String, item: String) -> String:
	if not BUNDLES.has(bid) or not (item in BUNDLES[bid].need): return "That doesn't belong in this bundle."
	if item in bundle_got(bid): return "That slot is already filled."
	if crops_of(item) <= 0: return "You do not have one."
	take_any(item, 1)
	if not s.has("bundles"): s["bundles"] = {}
	if not s["bundles"].has(bid): s["bundles"][bid] = []
	s["bundles"][bid].append(item)
	var out := "%s added. (%d/%d)" % [item_name(item), bundle_got(bid).size(), (BUNDLES[bid].need as Array).size()]
	if bundle_done(bid):
		s.gold += int(BUNDLES[bid].gold); stat_add("bundles")
		out += " %s complete! +%dg." % [BUNDLES[bid].n, int(BUNDLES[bid].gold)]
		if bundles_done() == BUNDLE_ORDER.size() and not flag_get("bundles_all"):
			s.flags["bundles_all"] = true; s.gold += BUNDLE_ALL_GOLD
			out += " The Hall of Plenty is full! +%dg." % BUNDLE_ALL_GOLD
	return out

# The hero's name. The Dani story (time together, three small scenes, breakfast every morning) only opens for a hero called Jon.
const HERO_NAMES := ["Jon", "Alex", "Sam", "Robin", "Ash", "Morgan", "Kit", "Rowan"]

func hero_name() -> String:
	return String(s.get("hero_name", ""))

func is_jon() -> bool:
	return hero_name().strip_edges().to_lower() == "jon"

func dani_bond() -> int:
	return int(s.get("dani_bond", 0))

# one visit a day; returns {"lines": [...], "reward": ""} for the world to play
func dani_time() -> Dictionary:
	if not is_jon(): return {"lines": [["Dani", "Mind the rows, friend."]]}
	if int(s.get("dani_day", -1)) == int(s.day): return {"lines": [["Dani", "We've had our hour today, Jon. Come and find me tomorrow."]]}
	s.dani_day = int(s.day); s.dani_bond = dani_bond() + 1; stat_add("dani_time")
	match dani_bond():
		3: s.en = float(max_en()); return {"lines": [["", "Dani has packed a picnic and found the one dry spot by the stream."], ["Dani", "You work too hard, Jon. Eat. Sit. Look at the water for five minutes."], ["", "Your energy is full."]]}
		6: s.bonus_en = int(s.get("bonus_en", 0)) + 5; return {"lines": [["", "At the Lantern Fair Dani drags you into the dance. You are terrible at it. She does not care in the slightest."], ["Dani", "I knitted this while you were down the mine. Don't lose it."], ["", "A warm scarf: +5 maximum energy."]]}
		10: s.bonus_en = int(s.get("bonus_en", 0)) + 10; s.flags["dani_home"] = true; return {"lines": [["Dani", "I've been thinking about breakfast. Not today's. All of them."], ["Dani", "Come home to the table, Jon. It'll be ready."], ["", "Dani cooks every morning from now on: +10 maximum energy."]]}
	var talk := ["Dani sits beside you at the edge of the field. 'Quiet days are my favourite days, Jon.'", "Dani laughs at something you said an hour ago and won't tell you which bit.", "'It was quiet in the meadow before you turned up. Quieter, anyway.'", "Dani hums while you rest. You stay longer than you meant to."]
	return {"lines": [["", talk[dani_bond() % talk.size()]]]}


# ---- Marriage. The courtship already runs on dani_bond; this is where it can go somewhere.
# Brann forges the ring, Dani decides, and the wedding is three days later on the village plaza.
# Like the rest of the Dani story this only opens for a hero called Jon.
const RING_GOLD := 2000
const RING_ORE := 15
const RING_BOND := 12        # time together before Brann will take the commission
const WED_WAIT := 3          # days between the proposal and the wedding

func has_ring() -> bool:
	return flag_get("ring")

func married() -> bool:
	return flag_get("married")

func engaged() -> bool:
	return int(s.get("wed_day", 0)) > 0 and not married()

func ring_offer() -> String:
	if not is_jon(): return ""
	if married() or engaged() or has_ring(): return ""
	if dani_bond() < RING_BOND: return ""
	if int(s.get("house", 0)) < 1: return ""
	return "Commission the ring  %dg + %d ore" % [RING_GOLD, RING_ORE]

func buy_ring() -> String:
	if ring_offer() == "": return "Brann has nothing for you today."
	if int(s.gold) < RING_GOLD or int(s.ore) < RING_ORE: return "That is %dg and %d ore." % [RING_GOLD, RING_ORE]
	s.gold -= RING_GOLD; s.ore -= RING_ORE
	set_flag("ring")
	return "Brann turns it over twice and says nothing for a while. 'Right. Give me till evening.'"

func propose() -> Dictionary:
	if married(): return {"lines": [["Dani", "You already did, Jon. It went well."]]}
	if engaged(): return {"lines": [["Dani", "Three days. I have counted them twice."]]}
	if not has_ring(): return {"lines": [["Dani", "You have something on your mind. Out with it, then."]]}
	s["wed_day"] = int(s.day) + WED_WAIT
	s.flags.erase("ring")
	set_flag("engaged")
	return {"lines": [["", "You hold out the ring. Dani looks at it, then at you, then back at it."],
		["Dani", "You went to Brann for this. Brann, who cannot keep a secret to save his life."],
		["Dani", "Half the village has known since Tuesday. They have been unbearable."],
		["Dani", "Yes, obviously. Three days. Wear something that is not covered in soil."]]}

# the wedding fires from new_day when the day arrives
func wedding_due() -> bool:
	return engaged() and int(s.day) >= int(s.get("wed_day", 0))

func wed() -> void:
	set_flag("married")
	s.flags.erase("engaged")
	s["wed_day"] = 0
	s["anniv"] = int(s.day)
	s.bonus_en = int(s.get("bonus_en", 0)) + 15
	s.flags["dani_home"] = true
	stat_add("wedding")

const SPOUSE_LINES := [
	["Dani", "Morning. There is tea in the pot and I have not touched your seeds."],
	["Dani", "I moved the watering can. It was in the doorway and I am tired of finding it with my shins."],
	["Dani", "Sit down for ten minutes. The field will still be there."],
	["Dani", "Odo asked after you. I said you were underground. He said that explains the smell."],
	["Dani", "I like this. The quiet, and you tramping mud through it."],
	["Dani", "If you're going down again, take the good lamp. I mean it."],
	["Dani", "Brann still brings up the ring. Every time. He is very proud of himself."],
	["Dani", "I had a go at the far rows while you were out. Don't look too closely."]]

func spouse_line() -> Dictionary:
	if int(s.get("anniv", 0)) > 0 and int(s.day) > int(s.anniv) and (int(s.day) - int(s.anniv)) % YEAR_DAYS == 0:
		s.gold += 500
		return {"lines": [["Dani", "A year today. Near enough, anyway, I stopped counting properly in winter."],
			["Dani", "I sold the scarf pattern to Marta. Half of that's yours, and don't argue."],
			["", "A year of marriage. +500g."]]}
	var i: int = (int(s.day) + int(s.get("dani_bond", 0))) % SPOUSE_LINES.size()
	return {"lines": [SPOUSE_LINES[i]]}

# Glasshouse: once bought, the starter field (12 x 7 plots) ignores the season
const GH_COST := 4000

# ---- the farm grows: you inherit the house and a tired old barn, and commission the rest from
# Brann as you can afford it. Nothing stands on the farm on day one that you did not earn.
const FARM_BUILDS := {
	"coop": {"n": "Chicken coop", "gold": 600, "stone": 20, "d": "Room for hens, and somewhere to put the eggs."},
	"silo": {"n": "Silo", "gold": 450, "stone": 30, "d": "Stores feed, and fills the troughs for you at dawn."},
	"stable": {"n": "Stable", "gold": 1400, "stone": 50, "d": "Houses your companions, and a mount to ride.", "need": "coop"},
	"mill": {"n": "Windmill", "gold": 1800, "stone": 60, "d": "Grinds wheat into flour for the kitchen.", "need": "silo"},
	"green": {"n": "Greenhouse", "gold": 3500, "stone": 100, "d": "Grow anything, in any season.", "need": "mill", "flag": "glasshouse"},
	"fishpond": {"n": "Fish pond", "gold": 1000, "stone": 40, "d": "Stock it with one kind of fish. It breeds to ten, then gives roe."},
}
const FARM_BUILD_ORDER := ["coop", "silo", "stable", "mill", "green", "fishpond"]

func build_flag(k: String) -> String:
	return String(FARM_BUILDS[k].get("flag", "built_" + k))

func has_build(k: String) -> bool:
	return flag_get(build_flag(k))

func build_locked(k: String) -> String:
	var b: Dictionary = FARM_BUILDS[k]
	if b.has("need") and not has_build(String(b.need)): return "Brann wants the %s up first." % FARM_BUILDS[String(b.need)].n.to_lower()
	return ""

func commission(k: String) -> String:
	if has_build(k): return "You already have one."
	var lock := build_locked(k)
	if lock != "": return lock
	var b: Dictionary = FARM_BUILDS[k]
	var bst: int = build_stone(int(b.stone))
	if int(s.gold) < int(b.gold) or stone() < bst: return "That costs %dg and %d stone. (You have %d stone; Brann sells it at %dg.)" % [int(b.gold), bst, stone(), STONE_PRICE]
	s.gold -= int(b.gold); stone_take(bst)
	set_flag(build_flag(k))
	stat_add("built")
	return "Brann will have the %s up by morning. (%dg and %d stone)" % [String(b.n).to_lower(), int(b.gold), bst]

func gh_owned() -> bool:
	return flag_get("glasshouse")

func in_glass(k: String) -> bool:
	if not gh_owned(): return false
	var xy: PackedStringArray = k.split(",")
	var x := int(xy[0]); var y := int(xy[1])
	return x >= 0 and y >= 0 and x < 12 and y < 7

func crop_ok(crop: String, k: String) -> bool:
	return season() in CROPS[crop].se or in_glass(k) or (0 in CROPS[crop].se and in_vale(k))

# v3.9: would this, planted out of doors today and watered every day, be ripe before the season turns and takes it?
func too_late(crop: String) -> bool: return not (season() + 1) % 4 in CROPS[crop].se and day_of_season() + int(CROPS[crop].days) > SEASON_DAYS
func doomed() -> int:      # what's in the ground that won't see next season
	return s.plots.keys().filter(func(k): var c: String = String(s.plots[k].get("crop", "")); return c != "" and not (season() + 1) % 4 in CROPS[c].se and not in_glass(k) and not (0 in CROPS[c].se and in_vale(k))).size()

# v3.5: the Winterless (VMAP in world_core.gd), where it's always spring
func in_vale(k: String) -> bool:
	var xy: PackedStringArray = k.split(",")
	return int(xy[0]) >= 110 and int(xy[1]) >= 28

func gh_buy() -> String:
	if gh_owned(): return "The glasshouse is already standing."
	if int(s.gold) < GH_COST: return "A glasshouse costs %dg." % GH_COST
	s.gold -= GH_COST; s.flags["glasshouse"] = true
	return "Glass panes rise over the old field. Crops there ignore the seasons!"
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
# 6 tools × 5 tiers (0=Basic, 1=Copper, 2=Iron, 3=Gold, 4=Iridium)
const TOOL_NAMES := [
	["Hoe", "Copper hoe", "Iron hoe", "Gold hoe", "Iridium hoe"],
	["Watering can", "Copper can", "Iron can", "Gold can", "Iridium can"],
	["Sickle", "Copper sickle", "Iron sickle", "Gold sickle", "Iridium sickle"],
	["Axe", "Copper axe", "Iron axe", "Gold axe", "Iridium axe"],
	["Pickaxe", "Copper pickaxe", "Iron pickaxe", "Gold pickaxe", "Iridium pickaxe"],
	["Fishing rod", "Copper rod", "Iron rod", "Gold rod", "Iridium rod"]
]
const FURN := {"rug": {"n": "Rug", "cost": 120, "c": 2}, "lamp": {"n": "Lamp", "cost": 90, "c": 2}, "table": {"n": "Table", "cost": 200, "c": 3}, "plant": {"n": "Potted plant", "cost": 60, "c": 1}, "bookcase": {"n": "Bookcase", "cost": 320, "c": 4}}
# v2.4: the totem beside you. It's always with you in a fight. Fighting fills its charge (s.tot_ch, one for each totem, kept
# with the save), and a full charge can be called. It grows with every guardian you lay to rest (tot_rank), and each has one
# deepening to earn (tot_deep_ok). Only the money side is once a day: tot_first(), the first floor or fight of the day.
const TOTEMS := [
	{"n": "Tarot Summoner", "tint": Color(0.9, 0.75, 1.0), "col": Color("c79bff"), "call": "The Full Hand",
		"deep": "Beaten at cards five times, it deals you in: the hand stays three seconds longer.", "need": "Win five card games in the valley"},
	{"n": "Stonewarden Knight", "tint": Color(0.78, 0.86, 1.0), "col": Color("8fbcff"), "call": "Hold the Line",
		"deep": "With Brann's rivets in its shield, holding the line mends a heart as well.", "need": "4 hearts with Brann, and 10 ore for the rivets"},
	{"n": "Fox-fire Mage", "tint": Color(1.0, 0.78, 0.7), "col": Color("ff9a5a"), "call": "Fox-fire Ring",
		"deep": "It's seen what lives under floor ten. The ring reaches further and burns for twice as long.", "need": "Clear floor 10 of the Descent"},
	{"n": "Thorn Warden", "tint": Color(0.75, 1.0, 0.78), "col": Color("8ee07a"), "call": "Thicket",
		"deep": "With a cutting from Wren's wood, the thicket holds longer and mends one more heart.", "need": "4 hearts with Wren, once you've been to Thornwood"},
]
# each day the Descent leans one totem's way (v2.7): its charge fills half as fast again down there, and it starts the day full
func tot_today(day: int = -1) -> int:
	var d: int = int(s.day) if day < 0 else day
	var ord: Array = [[0, 2, 1, 3], [3, 1, 0, 2], [2, 3, 1, 0], [1, 0, 3, 2]][posmod(d / 4, 4)]      # all four in every four days
	return int(ord[posmod(d, 4)])
const TOT_LEAN := 1.5
# how tough a foe is by floor: nothing extra to floor 5, then a little more on every one below
func foe_tough(fl: int) -> float: return 1.0 + 0.035 * float(clampi(fl - 5, 0, 40))

func guardian_hp(fl: int) -> float: return 22.0 + 2.0 * float(mini(fl, 60))

const TOT_HIT := 1.5
const TOT_KILL := 4.0
const TOT_PARRY := 8.0

func tot_i() -> int: return clampi(int(s.get("totem", 0)), 0, 3)
func tot_rank() -> int: return clampi(int(s.bosses), 0, 4)
func tot_ch(i: int = -1) -> float: return float(s.get("tot_ch", [0, 0, 0, 0])[tot_i() if i < 0 else i])
func tot_set(v: float, i: int = -1) -> void:
	if not s.has("tot_ch"): s["tot_ch"] = [0.0, 0.0, 0.0, 0.0]
	s.tot_ch[tot_i() if i < 0 else i] = clampf(v, 0.0, 100.0)
func tot_add(v: float) -> bool:                  # true when this is what filled it
	var was: float = tot_ch()
	tot_set(was + v); return was < 100.0 and tot_ch() >= 100.0
func tot_deep(i: int) -> bool: return flag_get("tot_deep%d" % i)
func tot_deep_ok(i: int) -> bool:
	match i:
		0:
			var n := 0
			for v in s.get("cg", {}).get("w", {}).values(): n += int(v)
			return n >= 5
		1: return hearts("brann") >= 4 and int(s.ore) >= 10
		2: return int(s.descent_best) >= 10
		3: return hearts("wren") >= 4 and flag_get("thorn_seen")
	return false
func tot_deepen(i: int) -> bool:
	if tot_deep(i) or not tot_deep_ok(i): return false
	if i == 1: s.ore = int(s.ore) - 10
	set_flag("tot_deep%d" % i); save(); return true
# how long a call lasts, how far it reaches and how hard it lands, at your rank
func tot_dur(i: int) -> float: return [8.0 + (3.0 if tot_deep(0) else 0.0), 5.0 + 0.5 * float(tot_rank()), 0.0, 2.5 + 0.25 * float(tot_rank()) + (1.0 if tot_deep(3) else 0.0)][i]
func tot_reach(i: int) -> float: return [600.0, 120.0, 170.0 + 10.0 * float(tot_rank()) + (40.0 if tot_deep(2) else 0.0), 210.0 + 10.0 * float(tot_rank())][i]
func tot_hit(i: int) -> float: return [1.0 + 0.15 * float(tot_rank()), 0.0, 5.0 + float(tot_rank()), 0.0][i]
func tot_mend(i: int) -> int: return [0, 2 if tot_deep(1) else 0, 0, 2 + (2 if tot_deep(3) else 0)][i]      # in half hearts
func tot_regen() -> float: return 18.0 - 1.5 * float(tot_rank())
func tot_sword() -> float: return 1.15 + 0.025 * float(tot_rank())

func tot_always(i: int) -> String:
	match i:
		0: return "A spirit fights beside you, a little harder for every guardian you've laid to rest. The day's first floor pays 25% more gold."
		1: return "+1½ hearts, +%d%% weapon damage, and the big hits hurt half a heart less." % int(round((tot_sword() - 1.0) * 100.0))
		2: return "Arrows hit twice as hard and set fire to things, and you roll sooner. Other weapons hit 8% softer."
	return "Mends half a heart every %d seconds. Rocks break in one hit, and give 1 more ore on the day's first floor." % int(round(tot_regen()))
func tot_call_text(i: int) -> String:
	match i:
		0: return "Three spirits deal themselves in for %d seconds. They go for menders and watchers first, and a shield won't stop them." % int(tot_dur(0))
		1: return "Nothing gets past the shield for %s seconds, whatever hits it is knocked silly, and shots go back where they came from.%s" % [String.num(tot_dur(1), 1).trim_suffix(".0"), " Mends a heart." if tot_deep(1) else ""]
		2: return "A ring of fire bursts out of you. Everything it touches keeps burning, shields or not, and it clears shots and marked ground."
	return "Thorns hold everything near you for %s seconds, pull shields down and choke the floor's vents. Mends %d heart%s." % [String.num(tot_dur(3), 1).trim_suffix(".0"), tot_mend(3) / 2, "" if tot_mend(3) == 2 else "s"]
# the money side: once a day, for the first floor or fight of it (it was the whole totem before v2.4)
func tot_first() -> bool: return not bool(fight.get("toff", false))
const MODS := {"swarm": "Swarm: more foes", "champ": "Champions: one tough foe", "bounty": "Bountiful: +50% gold", "frail": "Frail: foes are weaker", "quiet": "Quiet: fewer foes"}
const HOUSE_NAMES := ["Cottage", "Homestead", "Manor"]
const DANI_TIERS := [{"n": "Waterer", "cost": 150, "wage": 12}, {"n": "Harvester", "cost": 400, "wage": 25}, {"n": "Planter", "cost": 800, "wage": 40}]
const DECOR := {"fern": {"n": "Green tuft", "cost": 15, "p": "cl_tuft", "sc": 0.9}, "flowers": {"n": "Golden grass", "cost": 20, "p": "cl_tuftg", "sc": 0.9}, "tuftb": {"n": "Wheat patch", "cost": 30, "p": "cl_tuftb", "sc": 0.9}, "stump": {"n": "Stump", "cost": 30, "p": "cl_stump", "sc": 1.0}, "log": {"n": "Log", "cost": 35, "p": "cl_log", "sc": 1.1}, "log2": {"n": "Branch", "cost": 35, "p": "cl_log2", "sc": 1.1}, "post": {"n": "Signpost", "cost": 40, "p": "cl_post", "sc": 0.8}, "boulder": {"n": "Boulder", "cost": 60, "p": "cl_boulder", "sc": 0.95}, "rock2": {"n": "Ore rock", "cost": 70, "p": "cl_rock2", "sc": 0.95}, "pine2": {"n": "Young pine", "cost": 70, "p": "cl_pine2", "sc": 0.8}, "pine": {"n": "Pine", "cost": 90, "p": "cl_pine", "sc": 0.75}, "apple": {"n": "Apple tree", "cost": 150, "p": "cl_apple", "sc": 0.9}, "cherry": {"n": "Cherry tree", "cost": 150, "p": "cl_cherry", "sc": 0.9},
	# blown at Sefa's bench in the Amber Waste (v1.6), and the rug she gives you when she and Marta are speaking again
	"gl_sun": {"n": "Sunglass lamp", "stone": 25, "p": "wa_lampsun", "sc": 0.9, "need": "blown_gl_sun"}, "gl_sea": {"n": "Oasis lamp", "stone": 25, "p": "wa_lampsea", "sc": 0.9, "need": "blown_gl_sea"},
	"gl_chime": {"n": "Glass chimes", "stone": 30, "p": "wa_chime", "sc": 0.9, "need": "blown_gl_chime"}, "gl_rug": {"n": "Saltmarket rug", "stone": 15, "p": "wa_rug", "sc": 0.9, "need": "price_done"},
	# for the farm, from the Hartwood (v2.9): a table that brings them to you (world_wild.gd fa_tables), and the hart off the avenue
	"feeder": {"n": "Feeding table", "stone": 20, "p": "ht_table", "sc": 1.0, "need": "soft_boots"}, "st_hart": {"n": "Stone hart", "stone": 40, "p": "ht_hart", "sc": 1.0, "need": "hart_done"},
	# cut at the banker bench in the Old Quarry: once you've made one you can have as many as you've stone for
	"st_hare": {"n": "Stone hare", "stone": 25, "p": "og_hare", "sc": 0.8, "need": "cut_st_hare"}, "st_owl": {"n": "Stone owl", "stone": 25, "p": "og_owl", "sc": 0.8, "need": "cut_st_owl"},
	"st_dial": {"n": "Sundial", "stone": 35, "p": "og_dial", "sc": 0.9, "need": "cut_st_dial"}, "st_needle": {"n": "Lamp needle", "stone": 50, "p": "og_needle", "sc": 0.9, "need": "cut_st_needle"}, "pear": {"n": "Pear tree", "cost": 150, "p": "cl_pear", "sc": 0.9}, "rockb": {"n": "Big rock", "cost": 40, "p": "cl_rockb", "sc": 0.9}, "rockb2": {"n": "Mossy rock", "cost": 40, "p": "cl_rockb2", "sc": 0.9}}
# laid piece by piece on a 32px grid (hold Interact while walking): fences block, paths are ground tiles
# fences and paths are laid in stone (one a piece) since v0.45, not bought with gold
const LAY := {"fence": {"n": "Fence", "cost": 0, "stone": 1, "p": "fp_post", "sc": 1.0, "solid": true}, "cobble": {"n": "Cobble path", "cost": 0, "stone": 1, "p": "cl_cobble", "sc": 1.0, "tile": "cl_cobble"}, "dirt": {"n": "Brick path", "cost": 0, "stone": 1, "p": "cl_cobbleR", "sc": 1.0, "tile": "cl_cobbleR"}}
# laid piece by piece on a 32px grid (hold Interact while walking): fences block, paths are ground tiles
const GRID := {"fence": {"n": "Fence", "cost": 6, "p": "fp_post", "sc": 1.0, "solid": true}, "cobble": {"n": "Cobble path", "cost": 5, "p": "cl_cobble", "sc": 1.0, "tile": "cl_cobble"}, "dirt": {"n": "Brick path", "cost": 3, "p": "cl_cobbleR", "sc": 1.0, "tile": "cl_cobbleR"}}
const PRODUCTS := {"egg": {"sell": 22}, "wool": {"sell": 45}, "milk": {"sell": 55}, "truffle": {"sell": 70}, "duck_egg": {"sell": 35}, "goat_milk": {"sell": 65}, "cream": {"sell": 90}, "ostrich_egg": {"sell": 110}, "honey": {"sell": 85}, "honey_clover": {"sell": 150}, "honey_meadow": {"sell": 185}, "honey_heather": {"sell": 230}, "honey_frost": {"sell": 300}, "bone": {"sell": 40}, "feather": {"sell": 35}, "bright_feather": {"sell": 75}, "trinket": {"sell": 60}, "banana": {"sell": 50}, "pearl": {"sell": 300}, "geode": {"sell": 30}, "ancient_coin": {"sell": 120}, "amber_shard": {"sell": 90}, "glass_orb": {"sell": 100}, "fossil_antler": {"sell": 140}, "old_relic": {"sell": 200}, "ember_crystal": {"sell": 160}, "blight_gem": {"sell": 180}, "clay_idol": {"sell": 80}}
const FISH := {
	"minnow": {"sell": 10, "w": 30.0, "rd": 1}, "carp": {"sell": 22, "w": 22.0, "rd": 1}, "perch": {"sell": 32, "w": 18.0, "rd": 1},
	"trout": {"sell": 48, "w": 14.0, "rd": 2}, "pike": {"sell": 72, "w": 9.0, "rd": 2}, "goldfin": {"sell": 400, "w": 1.2, "rd": 3},
	"bass": {"sell": 38, "w": 16.0, "rd": 1, "se": [0, 1]}, "sunfish": {"sell": 30, "w": 14.0, "rd": 1, "se": [1]}, "salmon": {"sell": 60, "w": 12.0, "rd": 2, "se": [2]},
	"eel": {"sell": 85, "w": 8.0, "rd": 2, "se": [2, 3]}, "icefish": {"sell": 55, "w": 14.0, "rd": 2, "se": [3]},
	# the open sea off the Harbour Lantern (only rolled from the pier and the isle)
	"sardine": {"sell": 12, "w": 28.0, "rd": 1, "sea": true}, "herring": {"sell": 20, "w": 22.0, "rd": 1, "sea": true}, "mackerel": {"sell": 30, "w": 20.0, "rd": 1, "sea": true},
	"squid": {"sell": 52, "w": 13.0, "rd": 2, "sea": true}, "seabass": {"sell": 70, "w": 10.0, "rd": 2, "sea": true}, "lobster": {"sell": 115, "w": 6.0, "rd": 2, "sea": true},
	"tuna": {"sell": 160, "w": 4.0, "rd": 3, "sea": true}, "lanternfin": {"sell": 520, "w": 2.5, "rd": 3, "sea": true},
	# caught only in crab pots, never by the rod
	"crayfish": {"sell": 28, "w": 0.0, "rd": 1, "pot": true}, "crab": {"sell": 55, "w": 0.0, "rd": 1, "pot": true, "sea": true},
	# twelve more, spread across the seasons so every one of them has a week where it is worth going out
	"roach": {"sell": 16, "w": 24.0, "rd": 1, "se": [0, 1]}, "rudd": {"sell": 26, "w": 18.0, "rd": 1, "se": [0, 3]},
	"gudgeon": {"sell": 34, "w": 15.0, "rd": 1, "se": [1, 2]}, "tench": {"sell": 58, "w": 11.0, "rd": 2, "se": [1, 2]},
	"grayling": {"sell": 78, "w": 8.0, "rd": 2, "se": [2]}, "burbot": {"sell": 96, "w": 6.0, "rd": 2, "se": [3]},
	"mirrorcarp": {"sell": 210, "w": 3.0, "rd": 3, "se": [0, 1, 2]}, "mooneye": {"sell": 340, "w": 1.8, "rd": 3, "se": [3]},
	"pollack": {"sell": 36, "w": 18.0, "rd": 1, "sea": true, "se": [0, 3]},
	"gurnard": {"sell": 64, "w": 11.0, "rd": 2, "sea": true, "se": [1, 2]},
	"halibut": {"sell": 125, "w": 5.0, "rd": 2, "sea": true, "se": [2, 3]},
	"anglerfish": {"sell": 430, "w": 1.6, "rd": 3, "sea": true, "se": [3]},
	"prawn": {"sell": 40, "w": 0.0, "rd": 1, "pot": true, "sea": true},
	"whelk": {"sell": 22, "w": 0.0, "rd": 1, "pot": true, "sea": true},
	# Tidal Cove's rock pools (v0.61): "tide" keeps them out of every other water. The crescentfin lives only in the sea cave
	"blenny": {"n": "Rock blenny", "sell": 24, "w": 30.0, "rd": 1, "tide": true}, "wrasse": {"n": "Cuckoo wrasse", "sell": 44, "w": 16.0, "rd": 1, "tide": true, "se": [0, 1]},
	"boxfish": {"n": "Boxfish", "sell": 62, "w": 11.0, "rd": 2, "tide": true, "se": [1, 2]}, "pipefish": {"n": "Pipefish", "sell": 52, "w": 13.0, "rd": 2, "tide": true, "se": [2, 3]},
	"crescentfin": {"n": "Crescentfin", "sell": 240, "w": 1.0, "rd": 3, "tide": true},
	# Highland Ridge's tarn and Sunken Hollow's still water (v1.1). "tide" again keeps them to their own water (OWN_FISH)
	"vendace": {"n": "Vendace", "sell": 34, "w": 34.0, "rd": 1, "tide": true}, "char": {"n": "Mountain char", "sell": 48, "w": 18.0, "rd": 2, "tide": true}, "skyfin": {"n": "Skyfin", "sell": 230, "w": 1.0, "rd": 3, "tide": true},
	"mudloach": {"n": "Mud loach", "sell": 26, "w": 30.0, "rd": 1, "tide": true}, "glasseel": {"n": "Glass eel", "sell": 38, "w": 18.0, "rd": 1, "tide": true},
	"moonbream": {"n": "Moon bream", "sell": 52, "w": 14.0, "rd": 2, "tide": true}, "lampeye": {"n": "Lampeye", "sell": 236, "w": 1.0, "rd": 3, "tide": true},
	# the oasis in the Amber Waste (v1.6)
	"pupfish": {"n": "Oasis pupfish", "sell": 24, "w": 30.0, "rd": 1, "tide": true}, "mirrorback": {"n": "Mirrorback", "sell": 48, "w": 16.0, "rd": 2, "tide": true}, "sunscale": {"n": "Sunscale", "sell": 238, "w": 1.0, "rd": 3, "tide": true},
	# the Old Quarry's flooded sump (v1.5)
	"chalkdace": {"n": "Chalk dace", "sell": 22, "w": 30.0, "rd": 1, "tide": true}, "stoneperch": {"n": "Stone perch", "sell": 46, "w": 16.0, "rd": 2, "tide": true}, "oldswimmer": {"n": "Quarry wyrmling", "sell": 232, "w": 1.0, "rd": 3, "tide": true},
	# the four legendaries (v0.49): never rolled. Each is hunted through its own storyline, and the first
	# one landed is mounted in your house; after that one turns up now and then, worth a record, not money
	"dawnkoi": {"n": "Dawn koi", "sell": 50, "w": 0.0, "rd": 4, "se": [0], "leg": true},
	"lionmane": {"n": "Lionmane", "sell": 50, "w": 0.0, "rd": 4, "se": [1], "sea": true, "leg": true},
	"millqueen": {"n": "Millpond queen", "sell": 50, "w": 0.0, "rd": 5, "se": [2], "leg": true},
	"frostfin": {"n": "Frostfin", "sell": 50, "w": 0.0, "rd": 5, "se": [3], "leg": true},
}
const ANIMALS := {
	"hen": {"cost": 80, "prod": "egg", "sheet": "fr_hen_white", "sc": 3.0, "verb": "egg", "sp": "chicken"},
	"duck": {"cost": 120, "prod": "duck_egg", "sheet": "fr_duck_white", "sc": 3.0, "verb": "duck egg", "sp": "duck"},
	"sheep": {"cost": 250, "prod": "wool", "sheet": "fr_sheep_white", "sc": 2.0, "verb": "wool", "sp": "sheep"},
	"pig": {"cost": 300, "prod": "truffle", "sheet": "fr_pig_pink", "sc": 2.0, "verb": "truffle", "sp": "pig"},
	"goat": {"cost": 350, "prod": "goat_milk", "sheet": "fr_goat_brown", "sc": 2.0, "verb": "goat milk", "sp": "goat"},
	"cow": {"cost": 400, "prod": "milk", "sheet": "fr_cow_brown", "sc": 2.0, "verb": "milk", "sp": "cow"},
	"highland": {"cost": 550, "prod": "cream", "sheet": "fr_hcow_brown", "sc": 2.0, "verb": "cream", "sp": "hcow"},
	"ostrich": {"cost": 650, "prod": "ostrich_egg", "sheet": "fr_ost_brown", "sc": 2.0, "verb": "ostrich egg", "sp": "ostrich", "ride": 1.95},
	"horse": {"cost": 1200, "prod": "", "sheet": "fr_horse_bay", "sc": 2.0, "verb": "", "sp": "horse", "ride": 1.75},
}
const RANCH_CAP := [6, 12, 20]
const RANCH_UP := [0, 1600, 3200]
var rnsp := {}

func colours(sp: String, young: bool) -> Dictionary:
	if rnsp.is_empty():
		var f := FileAccess.open("res://art/rnsp.json", FileAccess.READ)
		if f != null: rnsp = JSON.parse_string(f.get_as_text())
	if not rnsp.has(sp): return {}
	var d: Dictionary = rnsp[sp]
	return d.get("b", {}) if young else d.get("a", {})

func young_ok(sp: String) -> bool:
	return not colours(sp, true).is_empty()

func sheet_of(a: Dictionary) -> String:
	var sh: String = a.get("sh", "")
	if sh == "": sh = ANIMALS[a.k].sheet
	if a.get("yg", false):
		var sp: String = ANIMALS[a.k].sp
		var ad := colours(sp, false)
		var yg := colours(sp, true)
		for cn in ad:
			if ad[cn] == sh and yg.has(cn): return yg[cn]
		if not yg.is_empty(): return yg.values()[0]
	return sh

func capacity() -> int:
	return RANCH_CAP[clampi(int(s.get("ranch", 0)), 0, 2)] + BARN_CAP[barn_lv()]

# the barn: upgrade it to house animals that do not fit in the paddocks (they live inside, pen 3)
const BARN_CAP := [0, 4, 8, 14]
const BARN_UP := [0, 900, 2200, 4500]
const BARN_NAMES := ["Old barn", "Restored barn", "Big barn", "Grand barn"]

func barn_lv() -> int:
	return clampi(int(s.get("barn", 0)), 0, 3)

func outdoor_cap() -> int:
	return RANCH_CAP[clampi(int(s.get("ranch", 0)), 0, 2)]

func outdoor_count() -> int:
	var n := 0
	for a in s.herd:
		if int(a.get("pen", 0)) != 3: n += 1
	return n

# the paddock trough (v0.45): one press feeds every animal outside, as the barn trough does inside
func paddock_feed_all() -> int:
	var n := 0
	for i in s.herd.size():
		if int(s.herd[i].get("pen", 0)) != 3 and feed_animal(i): n += 1
	return n

# the silo fills the troughs at dawn from the feed in stock: hungry animals first, as far as it goes
func silo_dawn_feed() -> int:
	if not has_build("silo"): return 0
	var n := 0
	for i in s.herd.size():
		if int(s.feed) <= 0: break
		if feed_animal(i): n += 1
	return n

func barn_feed_all() -> int:
	var n := 0
	for i in s.herd.size():
		if int(s.herd[i].get("pen", 0)) == 3 and feed_animal(i): n += 1
	return n

func barn_upgrade() -> String:
	var lv := barn_lv()
	if lv >= 3: return "The barn is fully upgraded."
	if int(s.gold) < int(BARN_UP[lv + 1]): return "That needs %dg." % int(BARN_UP[lv + 1])
	s.gold -= int(BARN_UP[lv + 1]); s.barn = lv + 1
	return "%s ready: room for %d more animals." % [BARN_NAMES[lv + 1], int(BARN_CAP[lv + 1]) - int(BARN_CAP[lv])]

# companions: young animals you adopt at the stable. One follows you; at 3 love it brings a gift each morning
const PETS := {
	"chick": {"sp": "chicken", "cost": 180, "gift": "egg"},
	"duckling": {"sp": "duck", "cost": 220, "gift": "duck_egg"},
	"lamb": {"sp": "sheep", "cost": 300, "gift": "wool"},
	"piglet": {"sp": "pig", "cost": 340, "gift": "truffle"},
	"kid": {"sp": "goat", "cost": 380, "gift": "goat_milk"},
	"calf": {"sp": "cow", "cost": 420, "gift": "milk"},
	"ostrich chick": {"sp": "ostrich", "cost": 600, "gift": "ostrich_egg"},
	"puppy": {"sp": "", "cost": 260, "gift": "bone", "cols": {"Brown": "pt_dog_brown", "Spotted": "pt_dog_spotted", "Black": "pt_dog_black", "Golden": "pt_dog_golden", "Beagle": "pt_dog_beagle"}},
	"kitten": {"sp": "", "cost": 240, "gift": "feather", "cols": {"Tabby": "pt_cat_tabby", "White": "pt_cat_white", "Black": "pt_cat_black", "Ginger": "pt_cat_ginger"}},
	"hamster": {"sp": "", "cost": 150, "gift": "hazelnut", "cols": {"Cream": "pt_hamster_cream", "Grey": "pt_hamster_grey", "Brown": "pt_hamster_brown", "Dark": "pt_hamster_dark"}},
	"parrot": {"sp": "", "cost": 450, "gift": "bright_feather", "cols": {"Red": "pt_parrot_red", "Blue": "pt_parrot_blue"}},
	"racoon": {"sp": "", "cost": 400, "gift": "trinket", "cols": {"Grey": "pt_racoon_grey"}},
	"monkey": {"sp": "", "cost": 520, "gift": "banana", "cols": {"Brown": "pt_monkey_brown", "Grey": "pt_monkey_grey", "Black": "pt_monkey_black"}}}
const PET_MAX := 4
const PET_NAMES := ["Biscuit", "Pepper", "Nutmeg", "Clover", "Pudding", "Maple", "Juniper", "Toffee",
	"Bramble", "Mabel", "Rook", "Tuppence", "Sorrel", "Pike", "Hazel", "Scrump"]

# Each kind of companion is good at one thing, and only the one walking at your heel does it.
# How well it works depends on how much it likes you.
const PET_PERKS := {
	"puppy": {"n": "Nose", "d": "Smells out what is buried. One of the valley's secrets a day, and more soft ground turned up each morning."},
	"kitten": {"n": "Mouser", "d": "Sits in the field all night. Some mornings the crows do not come at all, and when they do they take less."},
	"hamster": {"n": "Forager", "d": "Comes home with its cheeks full. More forage comes up around the valley."},
	"parrot": {"n": "Lookout", "d": "Sees the fish before you feel it. The bite comes sooner and you get told what is down there."},
	"racoon": {"n": "Magpie", "d": "Cannot leave small bright things alone. Leaves its takings on the doorstep."},
	"monkey": {"n": "Climber", "d": "Goes up after what you cannot reach. The berry bushes give more."}}

# love runs 0-20; the band it falls in decides how well the perk works and how often you get a gift
const PET_TIERS := [[0, "Wary"], [3, "Warming"], [7, "Friendly"], [12, "Devoted"], [17, "Inseparable"]]
const PET_LOVE_MAX := 20

func pets() -> Array:
	if not s.has("pets"): s.pets = []
	return s.pets

func pet_cols(k: String) -> Dictionary:
	if PETS[k].has("cols"): return PETS[k].cols
	return colours(String(PETS[k].sp), true)

func pet_active() -> int:
	var i: int = int(s.get("pet_on", -1))
	return i if i >= 0 and i < pets().size() else -1

func pet_tier(love: int) -> int:
	var t := 0
	for i in PET_TIERS.size():
		if love >= int(PET_TIERS[i][0]): t = i
	return t

func pet_tier_name(love: int) -> String:
	return String(PET_TIERS[pet_tier(love)][1])

# 0.0 with nobody at heel, rising to 1.0 for a companion that would follow you into the sea
func pet_power() -> float:
	var i: int = pet_active()
	if i < 0: return 0.0
	return float(pet_tier(int(pets()[i].love)) + 1) / float(PET_TIERS.size())

# the perk of whoever is at heel, or "" if that is nobody or the wrong animal for the job
func pet_perk() -> String:
	var i: int = pet_active()
	if i < 0: return ""
	return String(pets()[i].k)

func pet_perk_is(k: String) -> bool:
	return pet_perk() == k

func pet_names_free() -> Array:
	var used: Array = []
	for p in pets(): used.append(String(p.name))
	var out: Array = []
	for n in PET_NAMES:
		if not used.has(n): out.append(n)
	return out

func pet_buy(k: String, sheet: String, nm: String = "") -> String:
	if pets().size() >= PET_MAX: return "The stable has room for %d companions." % PET_MAX
	if int(s.gold) < int(PETS[k].cost): return "Not enough gold."
	s.gold -= int(PETS[k].cost)
	if nm == "":
		var free: Array = pet_names_free()
		nm = String(free[0]) if not free.is_empty() else PET_NAMES[int(s.get("pet_total", 0)) % PET_NAMES.size()]
	s.pet_total = int(s.get("pet_total", 0)) + 1
	pets().append({"k": k, "sh": sheet, "love": 0, "petted": false, "name": nm})
	if pet_active() < 0: s.pet_on = pets().size() - 1
	# nobody arrives to a dry bowl on their first day
	if int(s.get("bowl_day", -1)) < int(s.day): s.bowl_day = int(s.day)
	stat_add("companions")
	return "%s the %s is yours!" % [nm, k]

func pet_rename(i: int, nm: String) -> String:
	if i < 0 or i >= pets().size(): return ""
	var was: String = String(pets()[i].name)
	pets()[i].name = nm
	return "%s answers to %s now." % [was, nm]

func pet_pet(i: int) -> String:
	var p: Dictionary = pets()[i]
	Sfx.play("dog" if String(p.k) == "puppy" else ("bird" if String(p.k) == "parrot" else ("duck" if String(p.k) == "duckling" else "heal")), -3.0)
	if p.petted: return "%s leans into your hand, happy as ever. (love only grows once a day)" % p.name
	p.petted = true
	p.love = mini(int(p.love) + 1, PET_LOVE_MAX)
	return "%s nuzzles you. (%s, love %d/%d)" % [p.name, pet_tier_name(int(p.love)), int(p.love), PET_LOVE_MAX]

# ---- the water bowl by the farmhouse door. Fill it every day and they thrive; forget it and
# they stop gaining, and after three dry days they start losing heart. Exactly the chore
# Stardew gets right: tiny, free, and easy to feel bad about missing.
func bowl_full() -> bool:
	return int(s.get("bowl_day", -1)) == int(s.day)

func bowl_dry_days() -> int:
	return maxi(0, int(s.day) - int(s.get("bowl_day", 0)) - 1)

func bowl_fill() -> String:
	if pets().is_empty(): return "Nothing to fill it for yet."
	if bowl_full(): return "The bowl is already full to the brim."
	s.bowl_day = int(s.day)
	stat_add("bowl")
	Sfx.play("water", -4.0)
	var i: int = pet_active()
	if i >= 0: return "You top up the water bowl. %s drinks half of it straight off." % String(pets()[i].name)
	return "You top up the water bowl."

func pet_day(news: Array) -> void:
	var dry: int = bowl_dry_days()
	for i in pets().size():
		var p: Dictionary = pets()[i]
		p.petted = false
		if i != pet_active(): continue
		if dry >= 3:
			p.love = maxi(0, int(p.love) - 1)
			news.append("%s has been drinking out of puddles. The water bowl by the door has been dry %d days." % [String(p.name), dry])
			continue
		if dry >= 1:
			news.append("%s nosed the empty water bowl at you this morning." % String(p.name))
			continue
		p.love = mini(int(p.love) + 1, PET_LOVE_MAX)
		var tier: int = pet_tier(int(p.love))
		# a gift, more often the more they like you: never at Wary, every morning at Inseparable
		var r := RandomNumberGenerator.new(); r.seed = int(s.day) * 733 + i * 31
		if tier >= 1 and r.randf() < 0.18 + 0.22 * float(tier):
			inv_add("crops", String(PETS[p.k].gift))
			news.append("%s brought you a gift: %s." % [p.name, item_name(String(PETS[p.k].gift))])
		# the racoon's whole trick: it turns up with somebody else's money
		if String(p.k) == "racoon" and tier >= 1:
			var take: int = 20 + r.randi() % (40 + 30 * tier)
			s.gold += take
			news.append("%s left %dg on the doorstep. You decide not to ask." % [p.name, take])

const VERSION := "5.0.0"
const VERSION_DATE := "26 Dec 2026"
# mine easter eggs by floor (found in the hidden chambers); EGGS holds what they say and give
const MINE_EGGS := {2: "duck", 3: "frog", 4: "bell", 5: "ghost", 8: "cat", 9: "bat", 11: "totem", 13: "rock", 17: "bard", 21: "jon", 25: "map", 33: "dev", 42: "answer"}
const EGGS := {
	"duck": {"text": "A rubber duck sits on a stone, squeaking softly in the dark. Quack. You feel inexplicably better.", "gold": 25, "heal": true},
	"ghost": {"text": "A miner's ghost tips his hat. 'Mind the third circle, farmer. And never trust a cart on a Friday.' He leaves 2 ore behind.", "ore": 2},
	"bat": {"text": "A tiny bat has built a nest from lost coins. It squeaks politely at you. +60 gold.", "gold": 60},
	"rock": {"text": "A sign reads: TOTALLY NORMAL ROCK. Beneath it, rather suspiciously, is a purse of 300 gold.", "gold": 300},
	"jon": {"text": "Scratched into the wall: 'JON WAS HERE'. Under it a small stash glints. Lucky 777 gold.", "gold": 777, "ore": 7},
	"frog": {"text": "A small frog sits on a lily pad made of a coin. It ribbits, you are certain, in tune. +40 gold.", "gold": 40},
	"bell": {"text": "A cracked brass bell hangs from a beam. When you tap it, far above, a faint church tune answers back. +2 ore.", "ore": 2},
	"cat": {"text": "A very dusty cat regards you from a mining helmet. It has clearly been here longer than the mine has. You leave it some bread. It leaves you 90 gold.", "gold": 90},
	"totem": {"text": "A tiny stone carving of your totem, left by someone who believed in you before you arrived. You feel steady. Fully healed.", "heal": true, "gold": 50},
	"bard": {"text": "A skeleton in a feathered hat holds a lute. A note pinned to it: 'Free concerts, tips welcome.' You tip. It tips back, 120 gold.", "gold": 120},
	"map": {"text": "A miner's map, marked with the words 'HERE BE ROCKS' and an arrow pointing at more rocks. Beneath it, 4 ore and a little gold.", "gold": 80, "ore": 4},
	"dev": {"text": "A terminal glows on a ledge: 'if you can read this, the test passed.' A bag of gold sits beside it. 500 gold.", "gold": 500},
	"answer": {"text": "At the very bottom of everything, a plaque: 'THE ANSWER IS 42.' Below it, somebody has left a fortune and a towel. 4242 gold.", "gold": 4242, "ore": 12, "heal": true},
	"cache": {"text": "The Forgotten Miner's Cache. Somebody hid their savings here a long time ago. You take it, with respect.", "gold": 150, "ore": 3}}
const EL_NAME := ["Ember", "Tide", "Gale", "Stone"]
const EL_COL := [Color("ff7a3c"), Color("4aa8ff"), Color("8be8b8"), Color("d2a860")]

# colour of the element you are channelling; transparent until one is awake
func el_col() -> Color:
	var i: int = clampi(int(s.get("elem_sel", 0)), 0, 3)
	if bool(s.elems[i]): return EL_COL[i]
	for k in 4:
		if bool(s.elems[k]): return EL_COL[k]
	return Color(0, 0, 0, 0)

# is the day's first floor (the one the money perks are for) still to come?
func totem_ready() -> bool:
	return int(s.get("totem_day", -1)) != int(s.day)

func npc_sheet(id: String) -> String:
	return String(NPCS[id].get("sheet", "npc_" + id))

func hostile_open() -> bool:
	return bool(s.get("ch1_done", false))
# a guardian holds the way down on every 10th mine floor
const MINE_GUARDIANS := [
	{"n": "The Rubble Warden", "el": 3, "q": "Nothing passes the seventh door."},
	{"n": "Cinder Foreman", "el": 0, "q": "Shift is not over, farmer."},
	{"n": "The Drowned Hauler", "el": 1, "q": "The cart never came back up."},
	{"n": "Gale-Wing Wraith", "el": 2, "q": "I have been listening to your footsteps for an hour."},
	{"n": "The Gem-Eater", "el": 3, "q": "Shiny. Mine."},
	{"n": "Lamp-Keeper Moll", "el": 0, "q": "Put that lantern down. It is not yours."},
	{"n": "The Hollow Pickaxe", "el": 2, "q": "I dig. I dig. I dig."},
	{"n": "Deep Warden Orsk", "el": 1, "q": "Beyond me lies the answer. Or a very long fall."}]
const BOSSES := [
	{"n": "Aldric the Hollow King", "el": 3, "q": "I held the door. I would hold it again."},
	{"n": "Veyra of the Drowned Ship", "el": 1, "q": "Captain's orders: nobody leaves the ship."},
	{"n": "Thornmother", "el": 2, "q": "I kept the seed. I kept it for you."},
	{"n": "Vazgul the Forgemaster", "el": 0, "q": "Give me back the last thread."},
	{"n": "The Frostbound Sentinel", "el": 1, "q": "Winter keeps what it is given."},
	{"n": "Tidecaller of the Grotto", "el": 1, "q": "The water remembers every name."},
	{"n": "The Lich Lord", "el": 2, "q": "I counted your heartbeats. You have few left."},
	{"n": "The Echo King", "el": 3, "q": "Every voice down here is mine."},
]
# 8 realms of the Descent, 5 floors each (repeating after floor 40)
const REALMS := [
	{"n": "Cinder Stair", "ground": Color("3a3048"), "wash": Color(0.2, 0.08, 0.05, 0.3), "tile": "f5_t2", "g": "tf_slime_black", "a": "tf_gob_archer", "b": "tf_gob_spear", "boss": "tr_bknightC"},
	{"n": "Drowned Cellars", "ground": Color("2a3a4a"), "wash": Color(0.05, 0.2, 0.35, 0.35), "tile": "f5_t2", "g": "tf_slime_blue", "a": "tf_gob_archer", "b": "tf_myco_blue", "boss": "tr_demonessA"},
	{"n": "Rootvault", "ground": Color("2a4a2a"), "wash": Color(0.05, 0.25, 0.08, 0.3), "tile": "e2_g0", "g": "tf_slime_green", "a": "tf_gob_archer", "b": "tf_myco_green", "boss": "tr_stonegolem"},
	{"n": "Emberdeep", "ground": Color("5a2a1a"), "wash": Color(0.4, 0.1, 0.02, 0.35), "tile": "f5_t2", "g": "tf_slime_gold", "a": "tf_gob_archer", "b": "tf_myco_red", "boss": "tr_flamegolem"},
	{"n": "Frostbound Crypt", "ground": Color("5a6a7a"), "wash": Color(0.55, 0.7, 0.9, 0.3), "tile": "f5_t2", "g": "tf_slime_blue", "a": "tf_gob_archer", "b": "tf_myco_blue", "boss": "tr_demonE"},
	{"n": "Sunken Grotto", "ground": Color("1f4a4a"), "wash": Color(0.02, 0.3, 0.3, 0.35), "tile": "f5_t2", "g": "tf_slime_green", "a": "tf_gob_archer", "b": "tf_myco_green", "boss": "tr_demonessB"},
	{"n": "Arcane Sanctum", "ground": Color("3a2a5a"), "wash": Color(0.3, 0.1, 0.5, 0.35), "tile": "f5_t2", "g": "tf_slime_purple", "a": "tf_gob_archer", "b": "tf_myco_purple", "boss": "tr_warlock"},
	{"n": "Echoing Deep", "ground": Color("2a2038"), "wash": Color(0.2, 0.05, 0.3, 0.4), "tile": "f5_t2", "g": "tf_slime_black", "a": "tf_gob_archer", "b": "tf_myco_pink", "boss": "tr_bknightB"},
]
# outer lands: one guardian expedition each, unlocked once the four Forge guardians have fallen
const LANDS := [
	{"id": "frost", "n": "Frostmere Reach", "boss": "Rimeheart Warden", "q": "Nothing here melts.", "el": 1, "ground": Color("8aa4b4"), "wash": Color(0.8, 0.9, 1.0, 0.25), "tile": "e2_g1", "mon": "tr_bknightA", "g": "tf_slime_blue", "a": "tf_gob_archer", "b": "tf_myco_blue", "gold": 500, "item": "Ward robe"},
	{"id": "dunes", "n": "Sunscar Dunes", "boss": "Sunscar Sand Wyrm", "q": "The sand has teeth.", "el": 0, "ground": Color("c8a868"), "wash": Color(0.5, 0.3, 0.05, 0.2), "tile": "f5_t0", "mon": "tr_demonessB", "g": "tf_slime_gold", "a": "tf_gob_archer", "b": "tf_gob_spear", "gold": 550, "item": "Blast charm"},
	{"id": "fen", "n": "Drownfen", "boss": "Fenhulk", "q": "Come closer. The water is warm.", "el": 3, "ground": Color("3a4a2a"), "wash": Color(0.1, 0.2, 0.05, 0.4), "tile": "e2_g0", "mon": "tr_stonegolem", "g": "tf_slime_green", "a": "tf_gob_archer", "b": "tf_myco_green", "gold": 600, "item": "Vampire ring"},
	{"id": "peaks", "n": "Greyspine Peaks", "boss": "Old Greytusk", "q": "Nobody climbs this far for a friendly word.", "el": 3, "ground": Color("6a7480"), "wash": Color(0.6, 0.7, 0.85, 0.2), "tile": "f5_t2", "mon": "tr_flamegolem", "g": "tf_slime_purple", "a": "tf_gob_archer", "b": "tf_gob_spear", "gold": 700, "item": "Greytusk band (regen)"},
	{"id": "quarry", "n": "The Old Seam", "boss": "Quarry Colossus", "q": "You cut me out of the hill once. Try it again.", "el": 3, "ground": Color("8a7a66"), "wash": Color(0.45, 0.38, 0.28, 0.25), "tile": "f5_t2", "mon": "tr_stonegolem", "g": "tf_slime_gold", "a": "tf_gob_archer", "b": "tf_gob_spear", "gold": 450, "item": "Seam shard"}
]

func realm(fl: int) -> Dictionary:
	return REALMS[((maxi(fl, 1) - 1) / 5) % REALMS.size()]
# friendship people. role: shop / heal / smith
const NPCS := {
	"ashe": {"n": "Elder Ashe", "col": Color("b8a0d8"), "home": Vector2(515, 2712), "day": Vector2(1330, 2470), "eve": Vector2(1240, 2600), "role": ""},
	"marta": {"n": "Marta Reed", "col": Color("e8a060"), "home": Vector2(900, 2372), "day": Vector2(820, 2400), "eve": Vector2(1150, 2560), "role": "shop"},
	"brann": {"n": "Brann the Smith", "col": Color("909aa8"), "home": Vector2(1560, 2376), "day": Vector2(1640, 2400), "eve": Vector2(1340, 2600), "role": "smith"},
	"wick": {"n": "Wick", "col": Color("80c890"), "home": Vector2(2074, 2470), "day": Vector2(2180, 2480), "eve": Vector2(1240, 2420), "role": "heal"},
	"fenn": {"n": "Fenn the Curator", "col": Color("c8a0e8"), "home": Vector2(240, 900), "day": Vector2(240, 900), "eve": Vector2(240, 900), "role": "", "indoor": true},
	"bree": {"n": "Bree the Stablekeeper", "col": Color("e89858"), "home": Vector2(240, 900), "day": Vector2(240, 900), "eve": Vector2(240, 900), "role": "", "indoor": true},
	"odo": {"n": "Odo the Harbour Master", "col": Color("5aa8d8"), "home": Vector2(240, 900), "day": Vector2(240, 900), "eve": Vector2(240, 900), "role": "", "indoor": true},
	"wren": {"n": "Wren the Beekeeper", "col": Color("e8c860"), "home": Vector2(240, 900), "day": Vector2(240, 900), "eve": Vector2(240, 900), "role": "", "indoor": true},
	"tolly": {"n": "Tolly the Diver", "col": Color("5aa8d8"), "home": Vector2(2010, 2730), "day": Vector2(2020, 2780), "eve": Vector2(1450, 2600), "role": ""},
	"pip": {"n": "Guildmaster Pip", "col": Color("c89050"), "home": Vector2(240, 900), "day": Vector2(240, 900), "eve": Vector2(240, 900), "role": "", "indoor": true},
}
const TALK := {
	"fenn": [
		["Fenn. Curator, though there's not much to curate yet.", "Geodes are the thing. Brann cracks them, I display whatever falls out. Bring me one and I'll find it a pedestal."],
		["Aldric fell, they say. I've no relic of his, only a sketch. The museum has room for sad things too.", "History's mostly people who didn't tidy up. I'm grateful to them."],
		["The Rootvault's waking and the dust is lifting off my shelves on its own. I'm trying not to take it personally.", "If you find anything cracked that glows, tell me before you hit it with a pickaxe."],
		["Fire below. The amber shard in my case has gone warm. I've stopped leaving the lamp on at night.", "Curating's mostly waiting for the world to bring you something interesting."],
		["You've filled more of my pedestals than the last forty years of travellers put together. I mean that as the highest compliment.", "Come and sit. The coin's got a good story, if you've an hour."]],
	"bree": [
		["Mind the hamsters, they're under the bench and they go for ankles.", "Bree. Stablekeeper. If you get an animal, feed it before you pet it. They remember the order."],
		["Quiet in the stalls today. They felt the Cellars fall. Very tactful about it, animals.", "Pet them every day. Costs nothing and it's never wasted."],
		["My dog sleeps by the door on bad nights. She knows the Rootvault's awake.", "Whatever's down there, you come back. The companions need you to."],
		["The parrot's started whistling the village tune. I didn't teach it. I did not.", "A bird with opinions about music is the best sort of bird."],
		["You've made this the best stable the valley's seen. Keep the gifts coming, they're good luck.", "Come by for tea. No hurry. Kettle's always on."]],
	"odo": [
		["Odo. Harbour master, when there's a harbour worth mastering.", "Ferry's been broken two years and the gulls have got cocky. Don't feed them, whatever face they pull."],
		["Heard about the Cellars. The sea doesn't care about stone, but even I felt that one in my knees.", "A boat's a promise to come home. Remember that."],
		["The Rootvault stirs and the tide's gone strange. Fish are swimming in circles.", "When your work's done, come and fish with me. No hurry."],
		["Fire below, and the water's warm at the pier tonight. Coincidence? I stopped believing in those.", "Sardines for supper, as ever. Join me."],
		["Whatever you've done, the harbour feels lighter. Gulls have started singing.", "My door, my pier, my kettle. All yours."]],
	"wren": [
		["Don't stand in front of the hives, stand beside them. They read a shadow as weather.", "Wren. Eleven colonies and forty thousand opinions, none of them mine."],
		["Someone fell in the Cellars, I heard. The bees went quiet for an hour. They know things.", "Honey keeps. Grief doesn't, so eat the honey."],
		["The vines below are flowering out of season. My girls came home confused and cross.", "If a flower ever looks back at you, walk away from it."],
		["Fire below and the clover's early. Everything's out of step this year.", "Bring me a jar back when you can. I like knowing where it ends up."],
		["Eleven colonies and not a cross word all season. That's you, somehow.", "Take a jar. Take two. I'm not short."]],
	"pip": [
		["Guildmaster Pip. Four members, counting the dog.", "Contracts on the board. Take what you fancy, bring proof, I pay the same day. That's the whole of it."],
		["Aldric was guild once, years back. Never signed the book, mind, so officially he was nobody.", "Board's filling up. Word gets round when something's stirring."],
		["Three new members this month and all of them want the deep contracts. I keep saying no.", "You I'd say yes to. That's not flattery, that's paperwork."],
		["Rank's just a number I write down. But write it down I shall.", "There's a fire contract nobody will touch. Go on. You know you want to."],
		["Guild's never had a season like it. I've had to buy a bigger book.", "Dog's named after you now. Hope that's all right."]],
	"ashe": [
		["Settling in? The roof leaks over the pantry. Aldric never fixed it and nor will I.", "If you want me I'm usually by the lamps, or asleep. At my age they look much the same."],
		["Aldric fell, then. I told him the door would hold. I didn't tell him it would hold him too.", "The Cellars are next. Veyra was proud. Pride's how the Forge got her."],
		["I'll tell you something I've told nobody. The night of the Calling I was in the furnace room. I held the door while he asked.", "I was wrong, and the Rootvault grew out of my being wrong."],
		["Thornmother kept a seed from the Last Calling. She wouldn't give it up. She was right not to.", "One floor of fire left. After that the Forge decides what to do with you."],
		["The card's got no number because it was never meant to be a card. It's the way out. The Forge forgot there was one.", "Go as deep as you like. But come back to the lamps now and then. They like being remembered."]],
	"marta": [
		["Marta Reed. I mend nets and I buy whatever people drag out of holes.", "I don't ask what it was before. Prices are fair and the lamp's lit, which is more than the last shop managed."],
		["A crown fragment? From Aldric? Keep hold of that. It's worth more than gold to somebody I know.", "Drowned things come up the stair smelling of salt. They sell very well to people who miss the sea."],
		["My mother traded seeds with Thornmother, before I was born. She got a pot of something yellow and it lived. Tell her it lived.", "Oh. You can't tell her now, can you. Well. It still lives."],
		["Fire things pay poorly. Too much ash on everything. But I'll take them. Somebody should."],
		["Business is odd now. People come in just to say they're glad. I give them tea and a discount."]],
	"brann": [
		["You're the new one at Aldric's place. Thought so. You've the look of someone who's seen the roof.", "Brann. Bring me ore and I'll make your tools worth carrying. Bring me nothing and I'll still talk."],
		["Bone's just iron that gave up. Hit it where it's thinnest. That's advice from a man who's mostly arms."],
		["Vines in the Rootvault go for the joints. Tight sleeves, burn what you can, and don't trust anything with flowers on it."],
		["Vazgul's got my dad's tongs on his belt. He borrowed them, the week before. I'd like them back, if you see them. Not for any reason. I'd like to see if they fit."],
		["Made you a small thing. It's just a nail. Hold it when you're frightened. That's all it does, and it works every time."]],
	"wick": [
		["Wick. I patch people up and I don't charge, so don't start.", "There's a drawing pinned over the bench. You'll have questions about it. Not today."],
		["I slept right through last night. I didn't know you could do that. I got up twice to check."],
		["I always thought the vines were angry. They're not. They're lost, like everything else. Drawing them helps."],
		["The next floors are the last. I'd like you to come back. That's all. Please come back."],
		["I drew the card. Not what it looks like, because it doesn't look like anything. I drew what it felt like. Warm, like a hand."]],
	"tolly": [
		["You'll be wanting the pier. Mind the third plank, it's a liar.", "Tolly. I used to dive the cellars for dropped cards. Good money, cold work. Not anymore. Water's got opinions now."],
		["Veyra's gone? My gran was crew. Broke her ankle the week before, and got left on the quay in a filthy temper. I'm only here because of that ankle. I'll have a drink for the pair of them."],
		["Past the Cellars it's all green. Plants down there remember being people, I reckon. Be gentle with the ones that look sad."],
		["Ember folk are loud and brave and rotten at dodging. Use that."],
		["I'm going back to the water. Slowly. A foot at a time. It might forgive me."]],
}

var s := {}
var fight := {}
var fight_result := {}
var staging := false         # the whole village is standing together (the wedding, the ending)
var finale_fire := false     # the fire by the well, while the ending plays (world_end.gd)
var ret := {}            # where the hero was standing when a fight or a card game began (v0.60): room, pos, face, out, via

func _ready() -> void:
	reload()

# load whichever save slot is current (called at start-up and when the title screen changes slot)
func reload() -> void:
	fresh()
	if Save.data.has("g"):
		s.merge(Save.data["g"], true)

const LOOK_NAMES := [["Masculine", "Feminine"], ["Skin 1", "Skin 2", "Skin 3", "Skin 4"], ["Blue", "Green", "Red", "Purple", "Pink"], ["Black", "Brown", "Blonde", "Ginger"]]

func look_sheet() -> String:
	var l: Array = s.get("look", [0, 1, 0, 1])
	return "hl_%s%d%d%d" % ["MF"[clampi(int(l[0]), 0, 1)], clampi(int(l[1]), 0, 3) + 1, clampi(int(l[2]), 0, 4), clampi(int(l[3]), 0, 3)]

func ensure() -> void:
	var d := {"xp": {}, "mail": [], "shipped": {}, "summary": {}, "forage": [], "fday": 0, "totem": 0, "tot_ch": [0.0, 0.0, 0.0, 0.0], "cloud": false, "fpos": {}, "look": [0, 1, 0, 1], "en": 100.0, "tools": [0, 0, 0, 0, 0, 0], "q": {}, "wx": 0, "dani_t": 0, "house": 0, "furn": [], "decor": [], "bin": 0, "hv": 0, "ranch": 0}
	for k in d:
		if not s.has(k): s[k] = d[k]
	if s.dani and int(s.dani_t) < 1: s.dani_t = 1
	while s.runes.size() < 4: s.runes.append(false)
	if not s.has("cloud"): s.cloud = false
	if not s.has("fpos"): s.fpos = {}

# A season is fourteen days and a year is four of them. It used to be seven, which meant a
# five-day crop was planted once and the season was over before you felt it turn; at fourteen
# the existing crop times land where Stardew's do - a turnip seven times a season, a
# cauliflower twice. The week stays seven days, so there are two Lantern Fairs a season.
const SEASON_DAYS := 14
const YEAR_DAYS := SEASON_DAYS * 4

func season() -> int:
	return ((int(s.day) - 1) / SEASON_DAYS) % 4

func day_of_season() -> int:
	return (int(s.day) - 1) % SEASON_DAYS + 1

func day_of_year() -> int:
	return (int(s.day) - 1) % YEAR_DAYS + 1

func year_of() -> int:
	return (int(s.day) - 1) / YEAR_DAYS + 1

func season_name() -> String:
	return SEASONS[season()]

func comfort() -> int:
	var c := 0
	for f in s.furn: c += int(FURN[f].c)
	return c

func max_en() -> int:
	return 100 + 15 * int(s.house) + comfort() * 2 + (10 if bool(s.get("blessed", false)) else 0) + int(s.get("bonus_en", 0)) + int(pstat("max_en"))

func spend(n: float) -> bool:
	if bool(s.get("creative", false)): return true
	if float(s.en) < 0.01: return false
	n *= (1.0 - 0.03 * skill("farm")) * maxf(0.2, 1.0 - pstat("en_cost"))
	s.en = maxf(0.0, float(s.en) - n)
	return true

func farm_level() -> int:
	return maxi(mini(10, int(s.hv) / 25), skill("farm"))

func wx_name() -> String:
	return ["Clear", "Rain", "Storm", "Snow"][int(s.wx)]

var wx_lock := -1

func roll_weather() -> int:
	if wx_lock >= 0: return wx_lock
	var r := RandomNumberGenerator.new()
	r.seed = int(s.day) * 7919 + 13
	var x := r.randf()
	if day_of_season() == FEST_DAY: return 0 if season() != 3 else 3      # it never rains on a festival, and Lantern Night always has snow
	match season():
		0: return 1 if x < 0.28 else 0
		1: return 2 if x < 0.12 else (1 if x < 0.2 else 0)
		2: return 1 if x < 0.3 else 0
		_: return 3 if x < 0.4 else 0


# ---- the day's luck: one roll per day, the same for everything that asks, reported in the
# morning paper. Runs -1 (a bad day) to +1 (a very lucky one), like Stardew's daily fortune.
# It nudges odds; it never decides an outcome on its own.
const LUCK_NAMES := ["The spirits are furious today.", "The spirits are displeased.", "The spirits are neutral today.",
	"The spirits are in good humour.", "The spirits are very pleased with you!"]
func luck() -> float:
	var r := RandomNumberGenerator.new()
	r.seed = int(s.day) * 6271 + 991
	return clampf(r.randfn(0.0, 0.42), -1.0, 1.0)

func luck_band() -> int:
	var l := luck()
	if l < -0.45: return 0
	if l < -0.12: return 1
	if l < 0.12: return 2
	if l < 0.45: return 3
	return 4

func luck_name() -> String:
	return LUCK_NAMES[luck_band()]

const LUCK_SHORT := ["Very unlucky", "Unlucky", "Ordinary luck", "Lucky", "Very lucky"]
func luck_short() -> String:
	return LUCK_SHORT[luck_band()]

func fresh() -> void:
	s = {
		"gold": 60, "day": 1, "time": 7.0, "seeds": {"turnip": 6, "potato": 2}, "crops": {}, "ore": 0, "plots": {},
		"seed_sel": "turnip", "tool": "auto", "pack_rows": 3, "hb_row": 0, "hb_sel": 0, "last_weapon": "sword", "drops": [], "friend": {"ashe": 0, "marta": 0, "brann": 0, "wick": 0, "tolly": 0}, "talked": {}, "gifted": {}, "gave": {},
		"bosses": 0, "descent_best": 0, "mine_best": 0, "arena_best": 0, "chapter": 1, "intro": false, "elems": [false, false, false, false], "elem_sel": 0,
		"look": [0, 1, 0, 1], "totem": 0, "tot_ch": [0.0, 0.0, 0.0, 0.0], "cloud": false, "fpos": {}, "en": 100.0, "tools": [0, 0, 0, 0, 0, 0], "q": {}, "wx": 0, "dani_t": 0, "house": 0, "furn": [], "decor": [], "bin": 0, "hv": 0, "dani": false, "herd": [{"k": "hen", "fed": false, "ready": false, "pet": false, "love": 0}], "feed": 5, "forge": 0, "plate": 0, "camp": 0, "bars": 0, "lantern": false, "pos": [1000.0, 760.0], "runes": [false, false, false, false, false, false], "ch1_done": false, "flags": {},
		"xp": {}, "mail": [{"who": "Elder Ashe", "text": "Welcome to Lanternrest, little thread. The farm is yours now. Plant what Marta sells, keep the rows watered, put what you grow in the bin by the house, and come and see me in the village."}], "shipped": {}, "summary": {}, "forage": [], "fday": 0, "creative": false,
	}
	pack_reset(); spill.clear()
	pack_place("s:turnip", 6); pack_place("s:potato", 2)

func save() -> void:
	Save.data["g"] = s
	Save.save_game()

func hearts(id: String) -> int:
	return int(s.friend.get(id, 0)) / 10

# ---- Summonforge at the card table (cards.tscn): which deck each villager plays, and the prize
const CARD_PRIZE := 60
const CARD_RIVALS := {"brann": "ember", "pip": "ember", "wick": "grove", "wren": "grove", "fenn": "gloom", "tolly": "gloom", "ashe": "dawn", "odo": "dawn", "marta": "burrow", "bree": "burrow"}
var card_duel := {}

# called once when a game ends; pays the first win against each villager each day, and a game counts as time spent together
func card_reward(id: String, res: String) -> String:
	var cg: Dictionary = s.get("cg", {})
	for k in ["w", "l", "paid", "met"]:
		if not cg.has(k): cg[k] = {}
	s["cg"] = cg
	var nm: String = String(NPCS[id].n) if NPCS.has(id) else "Your rival"
	var day: int = int(s.day)
	var out := ""
	if int(cg.met.get(id, -1)) != day:
		cg.met[id] = day; add_friend(id, 2)
	if res == "win":
		cg.w[id] = int(cg.w.get(id, 0)) + 1
		if int(cg.paid.get(id, -1)) != day:
			cg.paid[id] = day; s.gold = int(s.gold) + CARD_PRIZE
			out = "You beat %s at Summonforge.  +%dg" % [nm, CARD_PRIZE]
		else:
			out = "You beat %s at Summonforge again. They only pay out once a day." % nm
	elif res == "loss":
		cg.l[id] = int(cg.l.get(id, 0)) + 1
		out = "%s beat you at Summonforge. Come back for a rematch." % nm
	else:
		out = "A draw with %s at Summonforge." % nm
	return out

func add_friend(id: String, pts: int) -> void:
	s.friend[id] = clampi(int(s.friend.get(id, 0)) + pts, 0, 100)
	home_mail(id)

# ---------------------------------------------------------------- friends' homes (v0.60)
# Everybody in the valley who can be befriended has a front door, and it opens at `h` hearts. The first look
# round finds a keepsake: a bit of who they are, a small gift, and a bonus (`fx`, read by pstat) that stays.
# After that there is one small kindness a day. None of it pays gold.
const HOMES := {
	"tolly": {"h": 2, "n": "Tolly's shack", "keep": "Two floats on one hook", "give": [["seeds", "crab_pot", 1]], "fx": {"zone": 0.03},
		"perk": "Your catch zone is wider when you fish.", "day": "Borrow a tin of bait", "dayfx": "Bites come faster until you sleep.",
		"text": ["Two cork floats hang on one hook. One's painted red, and worn. The other has never touched the water.", "\"My boy's,\" says a label, in Tolly's round hand. \"Take the red one. It's lucky, and it's bored.\""]},
	"wren": {"h": 3, "n": "Wren's cottage", "keep": "A press full of flowers", "give": [["crops", "bramblehoney", 2]], "fx": {"dbl": 0.05},
		"perk": "A better chance of picking two when you forage.", "day": "Help yourself to a spoon of honey", "dayfx": "+25 energy.",
		"text": ["A flower press, screwed down tight. Every page is dated, and every date has a line about the weather and nothing about the flowers.", "The last page has your name on it, and a daisy."]},
	"fenn": {"h": 3, "n": "Fenn's cottage", "keep": "The drawer of unsent letters", "give": [["crops", "ancient_coin", 1]], "fx": {"rock": 0.10},
		"perk": "You know where to strike: rocks and veins break faster.", "day": "Read Fenn's notes", "dayfx": "A hint at something still buried.",
		"text": ["Letters to other museums, all finished, none posted. They ask for nothing. They just describe the valley.", "The newest one describes you, quite accurately, down to the hat."]},
	"bree": {"h": 3, "n": "Bree's cottage", "keep": "A wall of paw prints", "give": [["feed", "", 10]], "fx": {"en_cost": 0.03},
		"perk": "You waste less effort: work costs a little less energy.", "day": "Fill a bag from the feed bin", "dayfx": "+2 feed.",
		"text": ["Paw prints in paint, hoof prints in clay, one enormous bird's foot in what looks like jam. Each has a name.", "There's a clean square at the bottom with a brush beside it, and the name of your farm."]},
	"marta": {"h": 3, "n": "Marta's cottage", "keep": "The first ledger", "give": [["seeds", "", 5]], "fx": {"max_en": 5},
		"perk": "Marta feeds you properly: +5 energy, for good.", "day": "Sit down to a bowl of stew", "dayfx": "+35 energy.",
		"text": ["The shop's first ledger. Page one: three turnips sold, one given away. The one given away is underlined.", "\"That's the one that kept the shop open,\" Marta has written beside it, much later."]},
	"brann": {"h": 3, "n": "Brann's cottage", "keep": "A very small horseshoe", "give": [["ore", "", 5]], "fx": {"dmg": 0.03},
		"perk": "You hold a blade better: a little more damage below.", "day": "Use his good whetstone", "dayfx": "+5% damage until you sleep.",
		"text": ["A horseshoe the size of a coin, badly made. The first thing he ever forged, for a mouse, he says, that never came back for a fitting.", "Under it, wrapped in cloth, the second. It's perfect."]},
	"odo": {"h": 3, "n": "Odo's cottage", "keep": "A chart with no land on it", "give": [["seeds", "crab_pot", 2]], "fx": {"zone": 0.02},
		"perk": "You read the water better: a slightly wider catch zone.", "day": "Check the tide table", "dayfx": "Shows what the sea is giving up today.",
		"text": ["A sea chart, every depth inked in by hand, and not one coastline. The sea is the part he wanted to remember.", "A single lamp is drawn in the corner. It's been coloured in recently."]},
	"wick": {"h": 3, "n": "Wick's cottage", "keep": "The jar marked 'for me'", "give": [["crops", "marshcap", 2]], "fx": {"max_en": 5},
		"perk": "Wick's morning tonic: +5 energy, for good.", "day": "Take the tonic he's left out", "dayfx": "+1 heart in fights until you sleep.",
		"text": ["Forty jars, each labelled for somebody in the valley. The one marked 'for me' is empty, and has been for a while.", "You fill it from the others. It takes a little from all of them."]},
	"pip": {"h": 3, "n": "Pip's cottage", "keep": "The old padded vest", "give": [["crops", "geode", 1]], "fx": {"hp": 1},
		"perk": "Pip's vest under your coat: +1 health in fights.", "day": "Look over the wall of maps", "dayfx": "Tells you about the next Descent floor.",
		"text": ["Every map of the Descent anyone has ever drawn, pinned over one another. No two agree.", "Pip's vest hangs beside them, darned a dozen times over the heart. A note: \"Wear it. I'm done being brave, it's your go.\""]},
}

func home_open(id: String) -> bool:
	return HOMES.has(id) and hearts(id) >= int(HOMES[id].h)

func home_kept(id: String) -> bool: return flag_get("home_" + id)

func home_stat(stat: String) -> float:
	var t := 0.0
	for id in HOMES:
		if home_kept(id): t += float(HOMES[id].fx.get(stat, 0.0))
	if stat == "zone" and flag_get("tom_done"): t += 0.02
	if stat == "en_cost" and flag_get("thorn_chest"): t += 0.05
	if stat == "dbl" and flag_get("thorn_book"): t += 0.05
	if stat == "max_en" and int(s.get("oak_week", -1)) == week(): t += 15.0
	if stat == "hp" and home_today("wick"): t += 2.0
	if stat == "hp" and flag_get("shell_full"): t += 1.0
	if stat == "dmg" and home_today("brann"): t += 0.05
	return t

func home_today(id: String) -> bool:
	return int(s.get("home_day", {}).get(id, -1)) == int(s.day)

# a letter apiece about the two places off the edge of the map, unless you've already found them
func place_mail() -> void:
	if not s.has("mail"): return
	for m in [[2, "fished", "tolly", "There's a pond on your farm and I've not seen a line in it. Rod out, face the water, and wait for the tug. Don't snatch. Everybody snatches."],
		[5, "mined", "brann", "There's a mine up the mountain pass, top of your farm. Take a pick. The first few floors are only rocks and bad manners. Come up when you're tired, not after."],
		[7, "inn_seen", "wick", "Nell does a supper at the Last Lamp, in Lower Town. It's hot, it's thirty gold, and everybody's in there by dark. You look like somebody who forgets to eat. I'd know."],
		[9, "obs_seen", "fenn", "If you should ever be on the hill in Brookside, over the river, you may see a door with a chart on it. It's locked. It isn't interesting. I thought I'd better say."],
		[10, "contracted", "pip", "The Guild's up on the mountain pass. There's a board, there's a fire, and there's a dog who'll be pleased to see you. I would be, too. It's been a bit quiet."],
		[12, "bell_rung", "ashe", "There's a Bell House in Lower Town. It's got a bell in it, and a rope. Nobody's rung it for a long while. I'm not telling you to. I'm telling you there's a rope."],
		[13, "stones_found", "wren", "There's a ring of stones in the long grass at Brookside. My girls won't fly across the middle. They go round. See what you make of it."],
		[3, "cards_told", "marta", "I've a box of Summonforge packs in, if you play. Three cards in each, and never one you've got already. Beat any of us across a table and you win one of ours. They all go in your card book: it's in your pause menu."],
		[4, "thorn_seen", "wren", "If you've an hour, walk out through the stone arch at the bottom corner of your farm. That's Thornwood. I lost some pages of my notebook in there, and I'd be glad of them."],
		[6, "hart_seen", "bree", "Go up the mountain pass and turn LEFT at the bottom, where there's a post. That's the old drovers' road. It goes to the Hartwood. There are deer!! Walk slowly. If you hold your breath you can hear them chewing."],
		[8, "cove_seen", "odo", "There are steps down to a beach past the lighthouse, at the east end of the quay. Go at low water, %s, or you'll only see the half of it." % LOW_TEXT],
		# v4.1: and on into the year. These wait till the way's open (the fifth thing), however late that is
		[15, "fen_seen", "odo", "There's a fen behind the Cinder Stair, off to the west of it. My grandad had something to do with it. Mind the edges. I've no reason for telling you."],
		[17, "ferry_fix", "tolly", "Odo's ferry has been tied up at the quay for years. He says it wants mending. It wants four hundred gold and somebody to go somewhere. He'd never ask."],
		[18, "ridge_seen", "brann", "The goat track off the top of the quarry bridge goes right up to Highland Ridge, now the wind's dropped. My father kept a light up there. Wrap up.", "ridge"],
		[19, "hollow_seen", "wick", "There's an arch at the back of the Hollow Fen. It's always been full of water, and I'm told it isn't now. I'm told there are plants. I'm not going on my own.", "hollow"],
		[21, "waste_seen", "marta", "The Salt Road's passable again, east out of Brookside. It goes to the Amber Waste, and there's a market there. Take water. If you should see anybody I know, you needn't say I asked.", "waste"],
		[23, "boathouse_seen", "tolly", "If you're down past the standing stones you'll see a boathouse. It's got a lock on it. It's got my lock on it. I only mention it."],
		[25, "under_seen", "bree", "You know the wood you're clearing, past your river? One of my goats fell down a hole in it! She's FINE. She came back with a mushroom. I think there's a lot of downstairs down there.", "land1"],
		[31, "wreck_seen", "odo", "Wreck on the beach at Tidal Cove. Best of the pickings come in with the autumn. Low water, %s. She was called the Obstinate." % LOW_TEXT],
		[36, "fbarn", "bree", "Nobody's been in the red barn over your river since I was little. You could put your harvest in it, and not have to walk it all home."],
		[40, "guild_board", "pip", "Quiet on the board. If you've a guardian or two you never went back for, they'd like the company. I'd like the paperwork."],
		[45, "vow_seen", "ashe", "There's a stone in the drowned temple in Sunken Hollow, for promises. We used to go down of a winter and make one. Only small ones. It knows if they're not.", "dry"]]:
		if m.size() > 4 and not flag_get("mail_" + String(m[1])) and not {"ridge": ridge_open(), "hollow": hollow_open(), "waste": waste_open(), "dry": flag_get("hollow_dry"), "land1": flag_get("land1")}[String(m[4])]: continue
		if int(s.day) < int(m[0]) or flag_get("mail_" + String(m[1])) or (m[1] == "mined" and not s.ch1_done): continue
		set_flag("mail_" + String(m[1]))
		if flag_get(String(m[1])) or (m[1] == "contracted" and stat("contracts") > 0) or (m[1] == "fished" and stat("fish") > 0) or (m[1] == "mined" and int(s.mine_best) > 0): continue
		s.mail.append({"who": String(NPCS[m[2]].n), "text": String(m[3])})

# the letter that says the door is open, once
func home_mail(id: String) -> void:
	if not home_open(id) or flag_get("homemail_" + id) or not s.has("mail"): return
	set_flag("homemail_" + id)
	s.mail.append({"who": String(NPCS[id].n), "text": "The door's on the latch for you now, any hour. Mine's %s. Have a look round, and don't mind the mess." % HOME_AT[id]})

const HOME_AT := {"tolly": "the shack by the pond on Pond Green", "fenn": "the pink cottage at the west end of North Lane", "marta": "the green cottage on North Lane, by the wall",
	"bree": "the timber cottage at the east end of North Lane", "wren": "the timber cottage at the west end of Garden Lane", "brann": "the red house on Garden Lane",
	"odo": "the pink cottage halfway along Garden Lane", "wick": "the white house on Garden Lane", "pip": "the green cottage at the east end of Garden Lane"}

func home_keepsake(id: String) -> Array:
	var h: Dictionary = HOMES[id]
	set_flag("home_" + id)
	var got: Array = []
	for g in h.give:
		match String(g[0]):
			"ore": s.ore += int(g[2]); got.append("%d ore" % int(g[2]))
			"feed": s.feed = int(s.feed) + int(g[2]); got.append("%d feed" % int(g[2]))
			"seeds":
				var k: String = String(g[1])
				if k == "":
					for c in CROP_ORDER:
						if season() in CROPS[c].se: k = c; break
					if k == "": k = "turnip"
				inv_add("seeds", k, int(g[2])); got.append("%d %s" % [int(g[2]), seed_name(k).to_lower()])
			_: inv_add("crops", String(g[1]), int(g[2])); got.append("%d %s" % [int(g[2]), item_name(String(g[1])).to_lower()])
	add_friend(id, 5)
	return [", ".join(PackedStringArray(got)), String(h.perk)]

# one small kindness a day; returns what to say
func home_daily(id: String) -> String:
	if home_today(id): return "That's today's. It'll be there again in the morning."
	if not s.has("home_day"): s["home_day"] = {}
	s.home_day[id] = int(s.day)
	match id:
		"wren": s.en = minf(float(max_en()), float(s.en) + 25.0); return "Dark, sharp heather honey. +25 energy."
		"marta": s.en = minf(float(max_en()), float(s.en) + 35.0); return "Leek and potato, and a heel of bread. +35 energy."
		"bree": s.feed = int(s.feed) + 2; return "Two scoops, levelled off with a stick. +2 feed."
		"brann": return "Eight strokes a side, the way he showed you. +5% damage until you sleep."
		"wick": return "It tastes of pond. You feel better at once. +1 heart in fights until you sleep."
		"tolly": return "The tin says LIVELY. It is. Bites come faster until you sleep."
		"odo":
			var fl: Array = []
			for k in FISH:
				if bool(FISH[k].get("sea", false)) and fish_ok(k, true): fl.append(item_name(k).to_lower())
			return "Low water %s. In the bay today: %s." % [LOW_TEXT, ", ".join(PackedStringArray(fl.slice(0, 8)))]
		"fenn":
			for i in OSECRETS.size():
				var o: Dictionary = OSECRETS[(i + int(s.day)) % OSECRETS.size()]
				if not osecret_found(String(o.id)): return "A page of Fenn's notes: \"Something under %s. A good dog would find it.\"" % String(o.where)
			return "Fenn's notes end with a line drawn under them. \"All found.\""
		"pip":
			var n: int = int(s.descent_best) + 1
			if n % 5 == 0: return "The next floor down is %d: %s. Pip has drawn a skull, and underlined it." % [n, BOSSES[clampi(n / 5 - 1, 0, BOSSES.size() - 1)].n]
			return "Floor %d, says the least burnt map: %s" % [n, ["winding halls, with more than one way round.", "one great hall, with pockets off it worth looking in.", "a string of rooms with narrow doors between them.", "a ring of rooms round a sealed vault. Look for the lever."][(n - 1) % 4]]
	return ""

# ---- Tidal Cove (v0.61)
# the tide: 1 is right out, 0 is right in. Out from 6 to 11 and 17 to 22, an hour on the turn either side
const LOW_TEXT := "6am to 11am, and 5pm to 10pm"
func tide_out(t: float = -1.0) -> float:
	var h: float = fposmod(float(s.time) if t < 0.0 else t, 24.0)
	return maxf(clampf(minf(h - 5.0, 12.0 - h), 0.0, 1.0), clampf(minf(h - 16.0, 23.0 - h), 0.0, 1.0))

func tide_low() -> bool: return tide_out() >= 0.98

# which low water this is, so a rock pool fills up again with each tide
func tide_no() -> int: return int(s.day) * 2 + (1 if float(s.time) >= 14.0 else 0)

func tide_text() -> String:
	var h: float = fposmod(float(s.time), 24.0)
	if tide_low(): return "low until %s" % ("11am" if h < 14.0 else "10pm")
	return "low again at %s" % ("6am" if h < 6.0 or h >= 22.0 else "5pm")

const SHELLS := ["cockle", "periwinkle", "scallop", "topshell", "razorshell", "cowrie", "sanddollar", "wentletrap"]
func shell_mark(id: String) -> void:
	if not id in SHELLS or s.get("shells", {}).has(id): return
	if not s.has("shells"): s["shells"] = {}
	s.shells[id] = int(s.day)
	msgs.append("Shell book: %s (%d/%d)." % [item_name(id).to_lower(), s.shells.size(), SHELLS.size()])
	if s.shells.size() >= SHELLS.size() and not flag_get("shell_full"):
		set_flag("shell_full")
		msgs.append("The shell book is full. You thread one of each on a cord: +1 health in fights, for good.")

const POOL_N := 2          # catches in one rock pool before it goes quiet until the next tide
const TIDE_FISH := {"blenny": 30.0, "wrasse": 16.0, "boxfish": 11.0, "pipefish": 13.0, "prawn": 14.0, "whelk": 14.0}
func pool_left(i: int) -> int:
	var r: Array = s.get("rpool", {}).get("p%d" % i, [-1, 0])
	return POOL_N if int(r[0]) != tide_no() else maxi(0, POOL_N - int(r[1]))

func pool_use(i: int) -> void:
	if not s.has("rpool"): s["rpool"] = {}
	var left: int = pool_left(i)
	s.rpool["p%d" % i] = [tide_no(), POOL_N - left + 1]

func fish_roll_tide(rng: RandomNumberGenerator, cave: bool = false) -> String:
	if cave and rng.randf() < 0.30: return "crescentfin"
	var tot := 0.0
	for k in TIDE_FISH: if fish_in(k): tot += float(TIDE_FISH[k])
	var r := rng.randf() * tot
	for k in TIDE_FISH:
		if not fish_in(k): continue
		r -= float(TIDE_FISH[k])
		if r <= 0.0: return k
	return "blenny"

# the wreck gives something up once a week
func wreck_take() -> Array:
	s["wreck_week"] = week()
	var r := RandomNumberGenerator.new(); r.seed = week() * 7717 + 13
	var it: String = ["geode", "ancient_coin", "glass_orb", "geode", "pearl"][r.randi() % 5]
	inv_add("crops", it, 1); inv_add("crops", "driftwood", 2)
	return [it, "%s and 2 driftwood" % item_name(it).to_lower()]

func wreck_ready() -> bool: return int(s.get("wreck_week", -1)) != week()

const BOAT_WOOD := 5
func boat_mend() -> String:
	if int(s.crops.get("driftwood", 0)) < BOAT_WOOD: return "She needs %d pieces of driftwood. You have %d." % [BOAT_WOOD, int(s.crops.get("driftwood", 0))]
	inv_take("crops", "driftwood", BOAT_WOOD); set_flag("cove_boat")
	return "Patched, caulked and afloat. She'll take you round to the old boathouse in Brookside, and back."

# ---- Highland Ridge and Sunken Hollow (v1.1)
# the ridge opens once the quarry bridge is up and the Gale circle's awake, so the wind lets you stand; the hollow
# once the Tide circle's awake and the water under the fen arch has dropped
func fen_lamps() -> int:      # the lamp road, v3.4 (world_fen.gd)
	var n := 0
	for i in range(1, 7): n += int(flag_get("fen_l%d" % i))
	return n
func fen_sight() -> int: return 3 if int(s.get("fen_light", -1)) == int(s.day) else 0      # a light from the lamp house, till you sleep
func ridge_open() -> bool: return quarry_open() and bool(s.elems[2])
func hollow_open() -> bool: return bool(s.ch1_done) and bool(s.elems[1])

# their own fish. A night fish only bites from dusk to dawn; the trophies are rare whatever the hour
const OWN_FISH := {"ridge": {"vendace": 34.0, "char": 18.0, "trout": 16.0, "salmon": 4.0, "skyfin": 1.6},
	"hollow": {"mudloach": 30.0, "eel": 16.0, "tench": 14.0, "glasseel": 20.0, "moonbream": 15.0, "lampeye": 1.6},
	"quarry": {"chalkdace": 34.0, "stoneperch": 20.0, "perch": 14.0, "tench": 10.0, "oldswimmer": 1.4},
	"fen": {"tench": 26.0, "eel": 24.0, "carp": 20.0, "perch": 14.0, "pike": 10.0},
	"hart": {"trout": 30.0, "tench": 22.0, "perch": 20.0, "pike": 7.0, "eel": 8.0},
	"waste": {"pupfish": 34.0, "mirrorback": 20.0, "carp": 14.0, "tench": 10.0, "sunscale": 1.4}}
const NIGHT_FISH := ["glasseel", "moonbream", "lampeye"]
func is_dark() -> bool: return fposmod(float(s.time), 24.0) >= 19.0 or fposmod(float(s.time), 24.0) < 5.0

func own_fish_pool(k: String) -> Dictionary:
	var w := {}
	for f in OWN_FISH[k]:
		if not fish_in(f) or (f in NIGHT_FISH and not is_dark()): continue
		w[f] = float(OWN_FISH[k][f]) * (2.0 if (f == "skyfin" and int(s.wx) == 3) or (f == "lampeye" and flag_get("work_choir")) else 1.0)
	return w

func fish_roll_own(rng: RandomNumberGenerator, k: String) -> String:
	var w: Dictionary = own_fish_pool(k)
	var tot := 0.0
	for f in w: tot += float(w[f])
	var r := rng.randf() * tot
	for f in w:
		r -= float(w[f])
		if r <= 0.0: return f
	return String(w.keys()[0])

# skysilver and lampglass: seams that take three days to be worth another look. Neither is worth much in gold; they're
# what the ridge line and the valley works are made of
const LODE_DAYS := 3
func lode_ready(id: String) -> bool:
	return int(s.day) - int(s.get("lodes", {}).get(id, -99)) >= LODE_DAYS

func lode_take(id: String, it: String, n: int = 1) -> bool:
	if not lode_ready(id): return false
	if not s.has("lodes"): s["lodes"] = {}
	s.lodes[id] = int(s.day); inv_add("crops", it, n); stat_add(it, n); xp_add("mine", 8)
	return true

# the Old Quarry (v1.5). Bluestone rests like the other lodes. The tram: a second way in, from behind the forge
const TRAM_BLUE := 3
const TRAM_STONE := 40
func tram_mend() -> String:
	if crops_of("bluestone") < TRAM_BLUE or stone() < TRAM_STONE:
		return "The tram's road has slipped. It wants %d bluestone for the setts and %d stone to pack behind them. You have %d and %d." % [TRAM_BLUE, TRAM_STONE, crops_of("bluestone"), stone()]
	inv_take("crops", "bluestone", TRAM_BLUE); stone_take(TRAM_STONE); set_flag("quarry_tram")
	return "You bed the setts, pack the back, and lean on the car. It rolls. It goes all the way down to the yard behind Brann's forge, and the horse brings it up again."

# ---- the Amber Waste (v1.6), east of Brookside. Sunglass rests like the other lodes, and like them it isn't worth selling.
#   the dig      five soft patches a day in the buried street. Twelve tiles come out of them, no more than two a day
#   the floor    twelve tiles laid at the old sun floor open the door in the cliff behind it: the Hall of Noon
#   the bench    Sefa's: five breaths, three good ones and the piece is yours to have on the farm
#   the stair    the second way in, mended from the desert end, down to Delvers' Landing
const SUN_TILES := 12
const DIG_N := 5
const STAIR_GLASS := 3
const STAIR_STONE := 40
const BLOWN := ["gl_sun", "gl_sea", "gl_chime"]
const BLOW_GLASS := 2
func waste_open() -> bool: return bool(s.ch1_done) and bool(s.elems[3])

func dig_done(i: int) -> bool: return int(s.get("wdig", {}).get(str(i), -1)) == int(s.day)
func tiles_out() -> int: return int(s.get("tiles", 0)) + int(s.get("tiles_laid", 0))
func dig_brush(i: int) -> Dictionary:
	if dig_done(i): return {"k": "", "text": "You've had that one up already today."}
	if not spend(3.0): return {"k": "", "text": "Too tired to dig."}
	if not s.has("wdig"): s["wdig"] = {}
	s.wdig[str(i)] = int(s.day); xp_add("mine", 4)
	if tiles_out() < SUN_TILES and int(s.get("tile_day", -1)) != int(s.day) * 10 + 2:
		s["tile_day"] = int(s.day) * 10 + (2 if int(s.get("tile_day", -1)) == int(s.day) * 10 + 1 else 1)
		s["tiles"] = int(s.get("tiles", 0)) + 1; stat_add("sun_tiles")
		return {"k": "tile", "text": "A piece of tile, the colour of toast. (%d of %d)" % [tiles_out(), SUN_TILES]}
	match (int(s.day) * 7 + i * 3) % 4:
		0: stone_add(5); return {"k": "stone", "text": "A course of somebody's wall. (+5 stone)"}
		1: inv_add("seeds", "fert_basic", 1); return {"k": "bone", "text": "Old bones, dry as biscuits. They'll do the garden good. (+1 basic fertilizer)"}
		2: s.feed = int(s.feed) + 2; return {"k": "feed", "text": "A jar of barley, sealed with wax. The hens won't ask how old it is. (+2 feed)"}
	stone_add(3); return {"k": "stone", "text": "Sand, and then different sand. (+3 stone)"}

func tiles_lay() -> int:
	var n: int = int(s.get("tiles", 0))
	s["tiles"] = 0; s["tiles_laid"] = mini(SUN_TILES, int(s.get("tiles_laid", 0)) + n)
	if int(s.tiles_laid) >= SUN_TILES: set_flag("sun_floor")
	return n

func stair_mend() -> String:
	if crops_of("sunglass") < STAIR_GLASS or stone() < STAIR_STONE:
		return "Half the steps have gone. It wants %d sunglass to fuse new ones and %d stone to stand them on. You have %d and %d." % [STAIR_GLASS, STAIR_STONE, crops_of("sunglass"), stone()]
	inv_take("crops", "sunglass", STAIR_GLASS); stone_take(STAIR_STONE); set_flag("glass_stair")
	return "You pack the stone, set the glass along the edges, and wait for noon. It runs, and settles, and goes hard with a noise like a finger round a cup. There are steps. They go down a very long way, and it's warm at the bottom."

func blow_next() -> String:
	for k in BLOWN: if not flag_get("blown_" + k): return k
	return ""

func blow_finish(job: String, score: int) -> String:
	xp_add("mine", 6 + score * 2); stat_add("glass_blown"); inv_take("crops", "sunglass", BLOW_GLASS)
	if score < 3: return "%d good breaths out of 5. It sags, and then it's a puddle. Sefa says hers did that for a year." % score
	if job == "": inv_add("crops", "lampglass", 1); return "%d out of 5. Clear, and even all the way round: good enough to put a flame behind. (+1 lampglass)" % score
	set_flag("blown_" + job); set_flag("blown_any")
	return "%s! It's yours to put out on the farm: Build, or the farm editor, %d stone each." % [String(DECOR[job].n), int(DECOR[job].stone)]

# the Saltmarket: three swaps a day, four once Marta and her sister are speaking. No money changes hands here either
const SALT_SWAPS := [["date", 3, "feed", "feed", 5], ["aloe", 3, "seeds", "fert_basic", 3], ["pricklypear", 3, "seeds", "fert_quality", 3], ["sandrose", 3, "seeds", "fert_quality", 2], ["pupfish", 3, "feed", "feed", 5], ["mirrorback", 2, "seeds", "fert_quality", 2], ["sunglass", 2, "stone", "stone", 14]]
func salt_swaps() -> Array:
	var ok: Array = range(SALT_SWAPS.size()).filter(func(i): return FISH.has(SALT_SWAPS[i][0]) or (FORAGE[SALT_SWAPS[i][0]].se as Array).is_empty() or season() in (FORAGE[SALT_SWAPS[i][0]].se as Array))
	var out: Array = []
	for j in mini(ok.size(), 4 if flag_get("price_done") else 3): out.append(ok[(int(s.day) + j * 2) % ok.size()] if ok.size() % 2 == 1 else ok[(int(s.day) + j) % ok.size()])
	return out
func salt_done(i: int) -> bool: return int(s.get("salt_day", {}).get(str(i), -1)) == int(s.day)
func salt_text(i: int) -> String:
	var w: Array = SALT_SWAPS[i]
	var got: String = String(FERTILIZERS[w[3]].n).to_lower() if FERTILIZERS.has(w[3]) else {"feed": "animal feed", "stone": "stone"}[w[3]]
	return "%d %s for %d %s" % [int(w[1]), item_name(String(w[0])).to_lower(), int(w[4]), got]
func salt_do(i: int) -> String:
	var w: Array = SALT_SWAPS[i]
	if salt_done(i): return "That one's gone for today."
	if crops_of(String(w[0])) < int(w[1]): return "You need %d %s. You have %d." % [int(w[1]), item_name(String(w[0])).to_lower(), crops_of(String(w[0]))]
	take_any(String(w[0]), int(w[1]))
	match String(w[2]):
		"feed": s.feed = int(s.feed) + int(w[4])
		"stone": stone_add(int(w[4]))
		_: inv_add(String(w[2]), String(w[3]), int(w[4]))
	if not s.has("salt_day"): s["salt_day"] = {}
	s.salt_day[str(i)] = int(s.day)
	return "Idra spits on her palm, thinks better of it, and nods. (%s)" % salt_text(i)

# the banker bench: plug and feather, five taps. Three good ones and the block comes away clean
const CUTS := ["st_hare", "st_owl", "st_dial", "st_needle"]
const CUT_BLUE := 2
func cut_next() -> String:
	for k in CUTS: if not flag_get("cut_" + k): return k
	return ""

func cut_finish(job: String, score: int) -> String:
	xp_add("mine", 6 + score * 2); stat_add("blocks_cut")
	if job == "eighth":
		if score < 3: return "It rings wrong, and you stop. No harm done. Whoever started this had all the time in the world, and so have you."
		set_flag("eighth_cut"); return "The last flake comes off, and the lamp in the middle is a lamp. That's the eighth stone, and it's finished."
	inv_take("crops", "bluestone", CUT_BLUE)
	if score < 3: stone_add(8); return "%d good taps out of 5. It splits across the bed. That's 8 stone, and a lesson." % score
	if job == "": stone_add(score * 5); return "%d out of 5. A clean block, and you square it up for building: %d stone." % [score, score * 5]
	set_flag("cut_" + job)
	return "%s! It's yours to put out on the farm: Build, or the farm editor, %d stone each." % [String(DECOR[job].n), int(DECOR[job].stone)]

# the miners' hoist, foot of the mountain pass to the head of it (v2.0)
const HOIST_ORE := 6
const HOIST_STONE := 40
func hoist_mend() -> String:
	if int(s.ore) < HOIST_ORE or stone() < HOIST_STONE:
		return "The miners' hoist. The rope's sound, but the wheel's rusted through and the footing's gone. It wants %d ore for a new wheel and %d stone. You have %d and %d." % [HOIST_ORE, HOIST_STONE, int(s.ore), stone()]
	s.ore = int(s.ore) - HOIST_ORE; stone_take(HOIST_STONE); set_flag("pass_hoist")
	return "You pack the footing, hang the wheel, and lean on it. The basket goes up past three waterfalls' worth of rock without so much as a creak. Foot to head, and no steps."

const LINE_SILVER := 3
const LINE_STONE := 30
func line_mend() -> String:
	if int(s.crops.get("skysilver", 0)) < LINE_SILVER or stone() < LINE_STONE:
		return "The goods line needs %d skysilver for the cable and %d stone for the footing. You have %d and %d." % [LINE_SILVER, LINE_STONE, int(s.crops.get("skysilver", 0)), stone()]
	inv_take("crops", "skysilver", LINE_SILVER); stone_take(LINE_STONE); set_flag("ridge_line")
	return "The wheel turns. The basket goes out over nothing at all, and comes back. It'll take you down to Fenn's hill, and up again."

# ---- the valley works (v1.1): four things put right by everybody at once, each paid for in shares: what you grow, what
# you catch or swap for it, and floors walked in the Descent. No gold in and none out. A share's kind:
#   crops   any produce, cheapest first      kcrop / kfish   one each of that many different kinds
#   item    a particular thing (id)          stone, ore      from what you carry
#   floors, swaps   counted from the day the work was started
const WORKS := {
	"road": {"n": "The Lamp Road", "at": "the road from the farm to the Square", "perk": "A lit road home: +5 energy, for good.",
		"d": "Lamps and flowers from the farm gate to the Square, so nobody ever has to walk it in the dark.",
		"shares": [{"k": "crops", "n": 40, "t": "Produce, to feed the crew"}, {"k": "stone", "n": 60, "t": "Stone, for footings"},
			{"k": "swaps", "n": 3, "t": "Swaps at the fish market, for rope"}, {"k": "floors", "n": 3, "t": "Descent floors, for lamp oil"}],
		"done": ["They light it at dusk, one after another, from the farm end. It takes four minutes. Nobody says anything until the last one.", "Marta says that's that, then, and everybody walks home the long way."]},
	"table": {"n": "The Long Table", "at": "the lawn south of the Square", "perk": "Supper at the Long Table once a week, any evening.",
		"d": "One table, long enough for everybody. Brann's measured it. It's longer than his shop.",
		"shares": [{"k": "kcrop", "n": 6, "t": "One each of six different crops"}, {"k": "kfish", "n": 6, "t": "One each of six different fish"},
			{"k": "item", "id": "driftwood", "n": 4, "t": "Driftwood, for the benches"}, {"k": "floors", "n": 5, "t": "Descent floors, for the ironwork"}],
		"done": ["It takes nine people to carry it and ten to tell them how. It goes down on the grass as if there'd always been a gap there.", "Wick sits at one end and Odo sits at the other, and they wave."]},
	"beacon": {"n": "The High Beacon", "at": "Highland Ridge", "perk": "The beacon's lit: +1 heart in every fight, for good.",
		"d": "The old beacon over the Long Fall. It hasn't been lit in fifty years, and it can be seen from everywhere.",
		"shares": [{"k": "item", "id": "skysilver", "n": 5, "t": "Skysilver, for the basket"}, {"k": "item", "id": "lampglass", "n": 3, "t": "Lampglass, against the wind"},
			{"k": "crops", "n": 25, "t": "Produce, for the keeper's shelf"}, {"k": "floors", "n": 5, "t": "Descent floors, for a fire that lasts"}],
		"done": ["Brann strikes it, because his father would have. It catches the first time. The snow goes gold right down to the trees.", "One by one, a long way down, people come out of their doors and look up."]},
	"choir": {"n": "The Drowned Choir", "at": "Sunken Hollow", "perk": "The Hollow's fish bite sooner after dark, and lampeyes come up twice as often.",
		"d": "The temple in the Hollow, dried out and swept, with its pools stocked and its lamps glazed.",
		"shares": [{"k": "item", "id": "lampglass", "n": 5, "t": "Lampglass, for the four lamps"}, {"k": "kfish", "n": 10, "t": "One each of ten fish, for the pools"},
			{"k": "swaps", "n": 4, "t": "Swaps at the fish market, for brushes"}, {"k": "floors", "n": 8, "t": "Descent floors, for the hinges"}],
		"done": ["Somebody hums, to see what the room does. The room hums back. After that there's no stopping them.", "You find out that Odo is a bass. You find out that everybody already knew except Odo."]}}
const WORK_ORDER := ["road", "table", "beacon", "choir"]

func work_open(id: String) -> bool:
	match id:
		"road": return int(s.bosses) >= 1
		"table": return int(s.bosses) >= 2
		"beacon": return flag_get("ridge_seen")
		"choir": return flag_get("hollow_dry")
	return false

func work_hint(id: String) -> String:
	return {"road": "when the first guardian has fallen", "table": "when the second guardian has fallen", "beacon": "when you've been up on Highland Ridge", "choir": "when the court in Sunken Hollow is dry"}[id]

func work_rec(id: String) -> Dictionary: return s.get("works", {}).get(id, {})
func work_done(id: String) -> bool: return flag_get("work_" + id)
func work_begun(id: String) -> bool: return not work_rec(id).is_empty()
func works_done() -> int: return WORK_ORDER.filter(func(w): return work_done(w)).size()

func work_begin(id: String) -> void:
	if work_begun(id) or not work_open(id): return
	if not s.has("works"): s["works"] = {}
	var g: Array = []
	for sh in WORKS[id].shares: g.append(0)
	s.works[id] = {"got": g, "kinds": [], "floors": stat("floors"), "swaps": stat("swaps")}
	# Brann's put his father's ironwork in already, if you asked him
	if id == "beacon" and flag_get("rota_done"): s.works[id].got[0] = int(WORKS.beacon.shares[0].n)

func work_have(id: String, i: int) -> int:
	var sh: Dictionary = WORKS[id].shares[i]
	if work_done(id): return int(sh.n)
	var r: Dictionary = work_rec(id)
	if r.is_empty(): return 0
	if String(sh.k) in ["floors", "swaps"]: return clampi(stat(String(sh.k)) - int(r[sh.k]), 0, int(sh.n))
	return mini(int(sh.n), int(r.got[i]))

# the base name of a crop or fish, whatever its quality
func base_id(it: String) -> String: return it.trim_suffix("_s").trim_suffix("_g")

# what you could put towards a share right now, cheapest first: [[id, count], ...]
func work_can(id: String, i: int) -> Array:
	var sh: Dictionary = WORKS[id].shares[i]
	var left: int = int(sh.n) - work_have(id, i)
	var out: Array = []
	if left <= 0 or not work_begun(id): return out
	match String(sh.k):
		"stone": if stone() > 0: out.append(["stone", mini(left, stone())])
		"ore": if int(s.ore) > 0: out.append(["ore", mini(left, int(s.ore))])
		"item":
			var n: int = mini(left, crops_of(String(sh.id)))
			if n > 0: out.append([String(sh.id), n])
		"crops", "kcrop", "kfish":
			var ks: Array = s.crops.keys().filter(func(k): return int(s.crops[k]) > 0 and (FISH.has(base_id(k)) and not is_leg(base_id(k)) if String(sh.k) == "kfish" else CROPS.has(base_id(k))))
			ks.sort_custom(func(a, b): return item_sell(a) < item_sell(b))
			var used: Array = (work_rec(id).kinds as Array).duplicate()
			for k in ks:
				if left <= 0: break
				if String(sh.k) == "crops":
					var m: int = mini(left, int(s.crops[k])); out.append([k, m]); left -= m
				elif not base_id(k) in used: used.append(base_id(k)); out.append([k, 1]); left -= 1
	return out

func work_give(id: String, i: int) -> int:
	var tot := 0
	for e in work_can(id, i):
		match String(e[0]):
			"stone": stone_take(int(e[1]))
			"ore": s.ore = int(s.ore) - int(e[1])
			_:
				inv_take("crops", String(e[0]), int(e[1]))
				if String(WORKS[id].shares[i].k) in ["kcrop", "kfish"]: s.works[id].kinds.append(base_id(String(e[0])))
		tot += int(e[1])
	s.works[id].got[i] = int(s.works[id].got[i]) + tot
	return tot

func work_ready(id: String) -> bool:
	if work_done(id) or not work_begun(id): return false
	for i in WORKS[id].shares.size(): if work_have(id, i) < int(WORKS[id].shares[i].n): return false
	return true

func work_finish(id: String) -> void:
	set_flag("work_" + id)
	for n in NPCS: add_friend(n, 6)
	if id == "road": s.bonus_en = int(s.get("bonus_en", 0)) + 5
	if works_done() >= WORK_ORDER.size() and not flag_get("works_all"): set_flag("works_all")

# ---- vows (v1.1): taken at the vow stone in Sunken Hollow's choir, kept in the Descent. They make it harder and pay no
# gold: a guardian beaten under a vow leaves a mark for each one kept, once a day for each guardian
const VOWS := {"thin": {"n": "The thin vow", "d": "Half your hearts"}, "dry": {"n": "The dry vow", "d": "Nothing to eat on the way down"}, "stone": {"n": "The stone vow", "d": "Foes are half as tough again"},
	"wind": {"n": "The wind vow", "d": "Foes are quicker on their feet"}, "crowd": {"n": "The crowd vow", "d": "Two more foes on every floor"}}
const VOW_SWAPS := [["skysilver", 1, 1], ["lampglass", 1, 1], ["geode", 3, 2], ["ember_crystal", 1, 4]]      # what the stone gives back: item, how many, marks
const VOW_HEART := 8                # marks for the heart it keeps for you, once
func vows() -> Array: return s.get("vows", [])
func vow_on(v: String) -> bool: return String(fight.get("mode", "")) == "descent" and v in vows()
func vow_toggle(v: String) -> void:
	if not s.has("vows"): s["vows"] = []
	if v in s.vows: s.vows.erase(v)
	else: s.vows.append(v)

func vow_settle(fl: int) -> String:
	if fl % 5 != 0 or vows().is_empty(): return ""
	s["vows_best"] = maxi(int(s.get("vows_best", 0)), vows().size())
	if not s.has("vow_deep"): s["vow_deep"] = {}
	for v in vows(): s.vow_deep[v] = maxi(int(s.vow_deep.get(v, 0)), fl)
	if int(s.get("vow_day", -1)) != int(s.day): s["vow_day"] = int(s.day); s["vow_fl"] = []
	if (s.vow_fl as Array).any(func(x): return int(x) == fl): return " Your vows held. (Already marked today.)"
	s.vow_fl.append(fl)
	s["vow_marks"] = int(s.get("vow_marks", 0)) + vows().size(); stat_add("vow_marks", vows().size())
	return " Your vows held: +%d mark%s for the vow stone." % [vows().size(), "" if vows().size() == 1 else "s"]

func vow_buy(i: int) -> String:
	var w: Array = VOW_SWAPS[i]
	if int(s.get("vow_marks", 0)) < int(w[2]): return "The stone stays a stone. It wants %d mark%s." % [int(w[2]), "" if int(w[2]) == 1 else "s"]
	s.vow_marks = int(s.vow_marks) - int(w[2]); inv_add("crops", String(w[0]), int(w[1]))
	return "It's warm for a moment, and there's something in the hollow where your hand was. +%d %s." % [int(w[1]), item_name(String(w[0])).to_lower()]

func vow_card() -> String:
	if int(s.get("vow_marks", 0)) < Cl.VOW_CARD: return "It wants %d marks for that." % Cl.VOW_CARD
	var crng := RandomNumberGenerator.new(); crng.randomize()
	var id: String = Cl.vow_card(crng)
	if id == "": return "You've every one of them already."
	s.vow_marks = int(s.vow_marks) - Cl.VOW_CARD
	return "There's a card in the hollow, dry as a bone: %s." % Cl.card_line(id)

func vow_heart() -> String:
	if flag_get("vow_heart"): return "You've had that off it already."
	if int(s.get("vow_marks", 0)) < VOW_HEART: return "It wants %d marks for that." % VOW_HEART
	s.vow_marks = int(s.vow_marks) - VOW_HEART; set_flag("vow_heart")
	return "Something in your chest sits up a bit straighter. (+1 heart in fights, for good.)"

# ---- the small days (v1.1): one more day in each season, on day 4, out where the season's best looked at
const EV_DAY := 4
const EVENTS := [
	{"id": "sunrise", "n": "First Light", "short": "Dawn", "room": "ridge", "h": [6.0, 11.0], "where": "Highland Ridge, by the beacon", "who": ["ashe", "wick", "fenn"], "act": "Watch it come up"},
	{"id": "firefly", "n": "Firefly Night", "short": "Flies", "room": "hollow", "h": [19.0, 23.5], "where": "Sunken Hollow, after dark", "who": ["bree", "wren", "tolly"], "act": "Catch five without a net"},
	{"id": "supper", "n": "Harvest Supper", "short": "Supper", "room": "", "h": [16.0, 21.0], "where": "the lawn south of the Square", "who": ["marta", "brann", "ashe", "wick"], "act": "Bring something to the table"},
	{"id": "sledge", "n": "The Sledge Race", "short": "Sledge", "room": "ridge", "h": [9.0, 16.0], "where": "Highland Ridge, at the top of the run", "who": ["pip", "bree", "brann"], "act": "Race"}]
func ev_today() -> Dictionary:
	if day_of_season() != EV_DAY: return {}
	var e: Dictionary = EVENTS[season()]
	if (String(e.room) == "ridge" and not ridge_open()) or (String(e.room) == "hollow" and not hollow_open()): return {}
	return e

func ev_now() -> Dictionary:
	var e := ev_today()
	return {} if e.is_empty() or float(s.time) < float(e.h[0]) or float(s.time) >= float(e.h[1]) else e

func ev_done() -> bool: return int(s.get("ev_day", -1)) == int(s.day)
func ev_finish(e: Dictionary, score: int) -> String:
	s["ev_day"] = int(s.day); stat_add("small_days")
	for w in e.who: add_friend(w, 8)
	var out := ""
	match String(e.id):
		"sunrise": inv_add("crops", "snowbell", 3); s.en = float(max_en()); out = "+3 snowbells, and you feel as if you'd slept for a week."
		"firefly":
			var n: int = 1 if score < 3 else (2 if score < 5 else 3)
			inv_add("crops", "lampglass", n); out = "%d out of 5. You let them all go again. +%d lampglass, from Wren." % [score, n]
		"supper": s.en = float(max_en()); inv_add("crops", "dish_tart", 2); out = "Full energy, and Marta sends you home with two tarts."
		"sledge":
			var m: int = 1 if score < 3 else (2 if score < 5 else 3)
			inv_add("crops", "skysilver", m); out = "%s +%d skysilver." % ["Last, but upright." if score < 3 else ("Second! The dog came first." if score < 5 else "First, by a hat."), m]
	var first: bool = not flag_get("ev_" + String(e.id))
	set_flag("ev_" + String(e.id))
	if first and EVENTS.all(func(x): return flag_get("ev_" + String(x.id))): s.bonus_en = int(s.get("bonus_en", 0)) + 5; out += " That's all four of the year's small days. (+5 energy, for good.)"
	return out

# ---- lamp hooks (v1.1): twelve old hooks where somebody used to hang a light. Hang one on each
const HOOK_N := 12
func hooks_lit() -> int:
	var n := 0
	for i in HOOK_N: if flag_get("hook_%d" % i): n += 1
	return n

func hook_light(i: int) -> String:
	if flag_get("hook_%d" % i): return "It's still burning."
	set_flag("hook_%d" % i); stat_add("hooks")
	if hooks_lit() >= HOOK_N:
		s.bonus_en = int(s.get("bonus_en", 0)) + 5; add_friend("ashe", 20)
		return "That's the last of the twelve. From up on the ridge you could follow them, one to the next, all the way home. (+5 energy, for good.)"
	return "You hang a lamp on it. (%d of %d)" % [hooks_lit(), HOOK_N]

# ---- pale ones (v1.1): now and then a fish or a flower comes up white. Worth no more than the others. You just know
const PALE := 0.025
func pale_roll(id: String, r: float) -> String:
	if r >= PALE: return ""
	if not s.has("pale"): s["pale"] = {}
	var first: bool = not s.pale.has(id)
	s.pale[id] = int(s.pale.get(id, 0)) + 1
	return "  It's a pale one!%s" % ("" if not first else "  (%d kind%s found)" % [s.pale.size(), "" if s.pale.size() == 1 else "s"])

# ---- the pin (v1.1): one thing to keep an eye on, under the goal. {"k": "work" | "story" | "dish" | "swap", "id"}
func pin_rows() -> Dictionary:
	var p: Dictionary = s.get("pin", {})
	if p.is_empty(): return {}
	var id: String = String(p.id)
	var rows: Array = []
	match String(p.k):
		"work":
			if work_done(id) or not work_begun(id): return {}
			for i in WORKS[id].shares.size(): rows.append([String(WORKS[id].shares[i].t).split(",")[0], work_have(id, i), int(WORKS[id].shares[i].n)])
			return {"n": WORKS[id].n, "rows": rows}
		"story":
			if St.status(id) != "active": return {}
			var sg: Dictionary = St.stage(id)
			if String(sg.do) == "bring":
				if int(sg.get("gold", 0)) > 0: rows.append(["Gold", int(s.gold), int(sg.gold)])
				if int(sg.get("ore", 0)) > 0: rows.append(["Ore", int(s.ore), int(sg.ore)])
				if int(sg.get("stone", 0)) > 0: rows.append(["Stone", stone(), int(sg.stone)])
				for it in sg.get("items", {}): rows.append([item_name(String(it)), crops_of(String(it)), int(sg.items[it])])
			elif String(sg.do) == "count": rows.append(["So far", St.count_of(id), int(sg.goal)])
			return {"n": St.STORIES[id].n, "rows": rows, "t": String(sg.t)}
		"dish":
			if not DISHES.has(id): return {}
			for it in DISHES[id].need: rows.append([item_name(String(it)), crops_of(String(it)), int(DISHES[id].need[it])])
			return {"n": DISHES[id].n, "rows": rows}
		"swap":
			var w: Array = QUAY_SWAPS[int(id)]
			return {"n": "Swap: %s" % swap_text(int(id)), "rows": [[item_name(String(w[0])), crops_of(String(w[0])), int(w[1])]], "t": "On the board today." if int(id) in quay_swaps() else "Not on the fish market's board today."}
	return {}

# ---- Thornwood (v0.60)
const THORN_PAGES := 4
func thorn_page(i: int) -> int:
	set_flag("thorn_p%d" % i)
	var n := 0
	for k in THORN_PAGES: if flag_get("thorn_p%d" % k): n += 1
	if n >= THORN_PAGES and not flag_get("thorn_book"): set_flag("thorn_book"); add_friend("wren", 20)
	return n

# the woodland pool: cold, shaded water. Its own mix of fish the valley already has
const WOOD_FISH := {"trout": 26.0, "grayling": 14.0, "perch": 20.0, "eel": 14.0, "burbot": 10.0, "minnow": 16.0, "tench": 10.0, "salmon": 8.0}
func fish_roll_wood(rng: RandomNumberGenerator) -> String:
	var tot := 0.0
	for k in WOOD_FISH: if fish_in(k): tot += float(WOOD_FISH[k])
	var r := rng.randf() * tot
	for k in WOOD_FISH:
		if not fish_in(k): continue
		r -= float(WOOD_FISH[k])
		if r <= 0.0: return k
	return "trout"

func dmg_mult() -> float:
	return 1.0 + 0.05 * int(s.forge)

func max_hp() -> int:
	return 12 + int(s.plate) + skill("combat") / 3 + int(pstat("hp")) + (1 if flag_get("work_beacon") else 0) + (1 if flag_get("vow_heart") else 0)

# Adds to what you carry. Crops and seeds go into the backpack's slots: what fits is added, what doesn't
# goes on the spill list (dropped at your feet by the world) and the overflow count is returned.
func inv_add(kind: String, id: String, n: int = 1) -> int:
	if kind == "crops":
		col_mark(id)
		if CROPS.has(id): stat_add("harvest", n)
		elif FISH.has(id):
			stat_add("fish", n)
			if bool(FISH[id].get("sea", false)): stat_add("seafish", n)
	if (kind == "crops" or kind == "seeds") and n > 0:
		return pack_gain(("c:" if kind == "crops" else "s:") + id, n)
	var d: Dictionary = s[kind]
	d[id] = int(d.get(id, 0)) + n
	return 0

func inv_take(kind: String, id: String, n: int = 1) -> bool:
	if bool(s.get("creative", false)): return true
	var d: Dictionary = s[kind]
	if int(d.get(id, 0)) < n: return false
	d[id] = int(d[id]) - n
	if kind == "crops" and s.q.has(id):
		var left: int = int(d[id])
		s.q[id][1] = mini(int(s.q[id][1]), left); s.q[id][0] = mini(int(s.q[id][0]), left - int(s.q[id][1]))
	return true

# ---------------------------------------------------------------- the backpack (v0.54)
# Items live in 40 slots (4 rows of 10, 30 open until Marta's fourth row). A slot is {id, n} where id is
# namespaced: "t:<tool>", "w:<weapon>", "s:<seed or placeable>" (counted in s.seeds), "c:<item>" (in s.crops).
# s.seeds and s.crops stay the totals every system reads; the slots are where those totals physically sit,
# and pack_sync() keeps the two in step every frame, so a gain no slot can hold is spilled instead of kept.
const PACK_MAX := 40
const PACK_ROW := 10
const STACK := 999
const WEAPONS := ["sword", "bow"]
const PACK_TOOLS := ["auto", "hoe", "can", "sickle", "axe", "pick", "shovel", "net", "rod"]
const ROW4_COST := 2500
var pack_unbounded := false     # the old selftests run with room for everything; the backpack tests switch it off
var spill: Array = []           # [{id, n}] gains that didn't fit, waiting for the world to drop them at your feet
var held: Dictionary = {}       # the stack on the inventory screen's cursor: {id, n, from}

func pack() -> Array:
	if typeof(s.get("pack")) != TYPE_ARRAY or (s.pack as Array).size() != PACK_MAX:
		pack_reset()
	return s.pack

func pack_rows() -> int:
	return clampi(int(s.get("pack_rows", 3)), 3, 4)

func pack_open() -> int:
	return pack_rows() * PACK_ROW

func ns_kind(id: String) -> String:
	match id.substr(0, 2):
		"t:": return "tool"
		"w:": return "weapon"
		"s:": return "seeds"
		"c:": return "crops"
	return ""

func ns_key(id: String) -> String:
	return id.substr(2)

func stackable(id: String) -> bool:
	return ns_kind(id) == "seeds" or ns_kind(id) == "crops"

# the starting rows: tools and the two weapons, then the seeds you start with
func pack_reset() -> void:
	var p: Array = []
	for i in PACK_MAX: p.append({"id": "", "n": 0})
	var first := ["t:auto", "w:sword", "t:hoe", "t:can", "t:sickle", "t:axe", "t:pick", "t:rod"]
	for i in first.size(): p[i] = {"id": first[i], "n": 1}
	p[10] = {"id": "w:bow", "n": 1}; p[11] = {"id": "t:shovel", "n": 1}; p[12] = {"id": "t:net", "n": 1}
	s["pack"] = p
	s["hb_row"] = 0; s["hb_sel"] = 0
	held = {}

func ledger(id: String) -> int:
	var k := ns_kind(id)
	if k == "seeds": return int(s.seeds.get(ns_key(id), 0))
	if k == "crops": return int(s.crops.get(ns_key(id), 0))
	return 1

func ledger_set(id: String, n: int) -> void:
	var d: Dictionary = s.seeds if ns_kind(id) == "seeds" else s.crops
	d[ns_key(id)] = maxi(n, 0)

func pack_count(id: String) -> int:
	var t := 0
	for e in pack():
		if String(e.id) == id: t += int(e.n)
	if not held.is_empty() and String(held.id) == id: t += int(held.n)
	return t

# how many more of an item the open slots can take
func pack_room(id: String) -> int:
	if pack_unbounded: return 1 << 30
	var r := 0
	var p := pack()
	for i in pack_open():
		var e: Dictionary = p[i]
		if String(e.id) == "": r += STACK if stackable(id) else 1
		elif String(e.id) == id and stackable(id): r += STACK - int(e.n)
	return r

func pack_fits(kind: String, id: String, n: int = 1) -> bool:
	return pack_room(("c:" if kind == "crops" else "s:") + id) >= n

func pack_free() -> int:
	var c := 0
	var p := pack()
	for i in pack_open():
		if String(p[i].id) == "": c += 1
	return c

# lays n of an item into the slots: tops up its stacks, then the first empty slot of the live row, then the
# rest in order. Returns what didn't fit (only when bounded).
func pack_place(id: String, n: int) -> int:
	var p := pack()
	var left := n
	if stackable(id):
		for i in pack_open():
			if left <= 0: break
			if String(p[i].id) == id and int(p[i].n) < STACK:
				var put: int = mini(left, STACK - int(p[i].n)); p[i].n = int(p[i].n) + put; left -= put
	var order: Array = []
	var r0: int = int(s.get("hb_row", 0)) * PACK_ROW
	for i in PACK_ROW: order.append(r0 + i)
	for i in pack_open():
		if not order.has(i): order.append(i)
	for i in order:
		if left <= 0: break
		if i >= pack_open(): continue
		if String(p[i].id) == "":
			var put2: int = mini(left, STACK if stackable(id) else 1)
			p[i] = {"id": id, "n": put2}; left -= put2
	return left

# a gain: as much as fits goes to the total and the slots, the rest spills
func pack_gain(id: String, n: int) -> int:
	var fit: int = mini(n, pack_room(id))
	if fit > 0:
		ledger_set(id, ledger(id) + fit)
		if not pack_unbounded: pack_place(id, fit)
	var over: int = n - fit
	if over > 0: spill.append({"id": id, "n": over})
	return over

# picks up a dropped item again (it was counted when first gained): returns how many it took
func pack_pickup(id: String, n: int) -> int:
	var fit: int = mini(n, pack_room(id))
	if fit <= 0: return 0
	if stackable(id): ledger_set(id, ledger(id) + fit)
	pack_place(id, fit)
	return fit

# keeps the slots in step with the totals, whatever changed the totals this frame
func pack_sync() -> void:
	var p := pack()
	if pack_unbounded:
		# tests: the totals are the truth; slots just drop what the totals no longer have
		for i in PACK_MAX:
			var e: Dictionary = p[i]
			if stackable(String(e.id)) and ledger(String(e.id)) <= 0: p[i] = {"id": "", "n": 0}
		return
	var ids := {}
	for k in s.seeds:
		if int(s.seeds[k]) > 0: ids["s:" + String(k)] = true
	for k in s.crops:
		if int(s.crops[k]) > 0: ids["c:" + String(k)] = true
	for e in p:
		if stackable(String(e.id)): ids[String(e.id)] = true
	if not held.is_empty() and stackable(String(held.id)): ids[String(held.id)] = true
	for id in ids:
		var want: int = ledger(id)
		var have: int = pack_count(id)
		if want > have:
			var over: int = pack_place(id, want - have)
			if over > 0:
				ledger_set(id, want - over)
				spill.append({"id": id, "n": over})
		elif want < have:
			var cut: int = have - want
			for i in range(PACK_MAX - 1, -1, -1):
				if cut <= 0: break
				if String(p[i].id) == id:
					var take: int = mini(cut, int(p[i].n)); p[i].n = int(p[i].n) - take; cut -= take
					if int(p[i].n) <= 0: p[i] = {"id": "", "n": 0}
			if cut > 0 and not held.is_empty() and String(held.id) == id:
				held.n = int(held.n) - cut
				if int(held.n) <= 0: held = {}
	# every tool and weapon you own sits in exactly one slot
	for t in PACK_TOOLS:
		_pack_ensure("t:" + t)
	for w in weapons_owned():
		_pack_ensure("w:" + w)

func _pack_ensure(id: String) -> void:
	var p := pack()
	var seen := false
	for i in PACK_MAX:
		if String(p[i].id) == id:
			if seen: p[i] = {"id": "", "n": 0}
			seen = true
	if not held.is_empty() and String(held.id) == id: seen = true
	if not seen: pack_place(id, 1)

# ---- the hotbar: one live row of the backpack
func hb_index() -> int:
	return clampi(int(s.get("hb_row", 0)), 0, 3) * PACK_ROW + clampi(int(s.get("hb_sel", 0)), 0, PACK_ROW - 1)

func hb_entry() -> Dictionary:
	return pack()[hb_index()]

# selects a slot of the live row and puts whatever is in it in your hand
func hb_select(i: int) -> void:
	s.hb_sel = clampi(i, 0, PACK_ROW - 1)
	hb_apply()

func hb_row_step(d: int) -> void:
	s.hb_row = posmod(int(s.get("hb_row", 0)) + d, pack_rows())
	hb_apply()

func hb_apply() -> void:
	var id := String(hb_entry().id)
	match ns_kind(id):
		"tool": s.tool = ns_key(id)
		"weapon": s.last_weapon = ns_key(id); s.tool = "auto"
		"seeds": s.seed_sel = ns_key(id); s.tool = "auto"
		_: s.tool = "auto"

# ---- the spear and the war hammer (v1.5). Brann makes them once you've been far enough down to need one. Neither beats
# the sword at everything: the spear reaches further and goes through a line of them but does less; the hammer hits a
# whole crowd and stops anything mid-swing, but it's slow to come up and you're open while it does.
#   reach/half   how far, and how wide either side: pixels off the line for the spear, an angle for the hammer
#   dmg, cd      one entry a step of the combo;   wind   the wait before a blow lands
const ARMS := {
	"spear": {"n": "Spear", "need": 5, "gold": 1200, "ore": 20, "reach": 118.0, "half": 18.0, "dmg": [1.0, 1.8], "cd": [0.27, 0.42], "kb": [130.0, 260.0], "hold": 2.4},
	"hammer": {"n": "War hammer", "need": 10, "gold": 2500, "ore": 40, "reach": 86.0, "half": 1.92, "dmg": [2.6], "cd": [0.34], "kb": [420.0], "wind": 0.35, "hold": 3.0}}

func arm_owned(k: String) -> bool: return flag_get("own_" + k)
func weapons_owned() -> Array: return WEAPONS + ARMS.keys().filter(func(k): return arm_owned(k))

func arm_label(k: String) -> String:
	var a: Dictionary = ARMS[k]
	if arm_owned(k): return ""
	if int(s.descent_best) < int(a.need): return "%s  (once you've cleared Descent floor %d)" % [a.n, int(a.need)]
	return "%s  %dg + %d ore" % [a.n, int(a.gold), int(a.ore)]

func arm_buy(k: String) -> String:
	var a: Dictionary = ARMS[k]
	if arm_owned(k): return "You've got one."
	if int(s.descent_best) < int(a.need): return "\"Clear floor %d of the Descent first. I'm not making you something you'll only trip over.\"" % int(a.need)
	if int(s.gold) < int(a.gold) or int(s.ore) < int(a.ore): return "Needs %dg and %d ore." % [int(a.gold), int(a.ore)]
	if not pack_unbounded and pack_free() < 1: return "Your backpack is full. Make room first."
	s.gold -= int(a.gold); s.ore -= int(a.ore); set_flag("own_" + k); _pack_ensure("w:" + k)
	return "Brann hands you the %s. It's in your backpack: put it on the hotbar to use it." % String(a.n).to_lower()

# does this blow land on something at `at`, `r` across, swung from `from` along `dir`? `more` is extra reach
func arm_hits(k: String, from: Vector2, dir: Vector2, at: Vector2, r: float, more: float = 0.0) -> bool:
	var a: Dictionary = ARMS[k]
	var to: Vector2 = at - from
	if k == "spear":
		var along: float = to.dot(dir)
		return along > -8.0 and along <= float(a.reach) + more + r and absf(to.cross(dir)) <= float(a.half) + r * 0.6
	return to.length() <= float(a.reach) + more + r and (to.length() < 26.0 or absf(dir.angle_to(to)) <= float(a.half))

# the weapon X swings: the one in hand, else the last one you held
func weapon_now() -> String:
	var id := String(hb_entry().id)
	if ns_kind(id) == "weapon": return ns_key(id)
	return String(s.get("last_weapon", "sword"))

func pack_name(id: String) -> String:
	match ns_kind(id):
		"tool": return "Auto" if ns_key(id) == "auto" else String({"hoe": "Hoe", "can": "Watering can", "sickle": "Sickle", "axe": "Axe", "pick": "Pickaxe", "shovel": "Shovel", "net": "Bug net", "rod": "Fishing rod"}.get(ns_key(id), ns_key(id).capitalize()))
		"weapon": return {"sword": "Sword", "bow": "Bow", "spear": "Spear", "hammer": "War hammer"}.get(ns_key(id), ns_key(id).capitalize())
		"seeds":
			var k := ns_key(id)
			if CROPS.has(k): return "%s seeds" % k.capitalize()
			return seed_name(k)
		"crops": return item_name(ns_key(id))
	return ""

# 0-4 for the tools that upgrade, -1 for the rest
func tool_tier_of(k: String) -> int:
	var idx: int = ["hoe", "can", "sickle", "axe", "pick", "rod"].find(k)
	if idx < 0: return -1
	return clampi(int(s.tools[idx]), 0, 4)

# [atlas piece, tint] for a slot's icon ("" = draw the word AUTO)
func pack_icon(id: String) -> Array:
	var k := ns_key(id)
	match ns_kind(id):
		"tool":
			if k == "auto": return ["", Color.WHITE]
			var t: int = tool_tier_of(k)
			var lvl: int = mini(t + 1, 4) if t >= 0 else 1
			var nm: String = String({"hoe": "ti_hoe%d", "can": "ti_can%d", "sickle": "ti_sickle%d", "axe": "ti_axe%d", "pick": "ti_pick%d", "rod": "ti_rod%d", "shovel": "ti_shovel2", "net": "ti_net1"}.get(k, ""))
			var icon: String = (nm % lvl) if nm.contains("%d") else nm
			return [icon, Color(0.82, 0.68, 1.0) if t == 4 else Color.WHITE]
		"weapon": return ["wi_" + k, Color.WHITE]
		"seeds":
			if k == "sprinkler": return ["ti_can3", Color(0.75, 0.9, 1.0)]
			if k == "scarecrow": return ["g_d_scare", Color.WHITE]
			return ["f_i_" + k, Color.WHITE]
		"crops": return item_icon(k)
	return ["", Color.WHITE]

# v0.54.1: every carried thing has a real picture. A third entry, true, asks for a plate under it (a cooked
# dish shown by its main ingredient). Cooked dishes with a fitting Ninja Adventure food picture use that.
const DISH_ICON := {"stew": ["na_noodle", Color.WHITE], "soup": ["na_noodle", Color(0.8, 1.0, 0.8)], "fishstew": ["na_noodle", Color(1.0, 0.88, 0.7)],
	"chowder": ["na_noodle", Color(1.0, 0.97, 0.88)], "roast": ["na_meat", Color.WHITE], "skewers": ["na_yakitori", Color.WHITE], "smoked": ["na_beaf", Color.WHITE],
	"tea": ["na_tea", Color.WHITE], "ration": ["na_onigiri", Color.WHITE], "honeycake": ["na_honey", Color.WHITE], "platter": ["na_sushi2", Color.WHITE],
	"feast": ["na_sushi", Color.WHITE], "terrine": ["na_beaf", Color(0.85, 0.95, 0.8)]}

# animal products and their makings (Ninja Adventure milk pot and honey, the gathering pack's egg, a cheese
# drawn to match), each with a tint to tell the kinds apart
const PRODUCT_ICON := {"egg": ["g_m_egg", Color.WHITE], "duck_egg": ["g_m_egg", Color(0.82, 0.95, 0.9)], "ostrich_egg": ["g_m_egg", Color(1.0, 0.92, 0.75)],
	"milk": ["na_milk", Color.WHITE], "goat_milk": ["na_milk", Color(1.0, 0.95, 0.85)], "cream": ["na_milk", Color(1.0, 1.0, 0.82)],
	"truffle": ["na_nut2", Color(0.62, 0.5, 0.42)], "honey": ["na_honey", Color.WHITE], "honey_clover": ["na_honey", Color(1.0, 0.96, 0.85)],
	"honey_meadow": ["na_honey", Color(1.0, 0.9, 0.7)], "honey_heather": ["na_honey", Color(0.95, 0.82, 0.95)], "honey_frost": ["na_honey", Color(0.85, 0.95, 1.0)],
	"cloth_wool": ["na_scroll", Color(1.0, 0.97, 0.92)], "cheese_milk": ["na_cheese", Color.WHITE], "cheese_goat_milk": ["na_cheese", Color(1.0, 0.97, 0.86)]}

func icon_ok(k: String) -> bool:
	return Art.atlas.has(k)

func item_icon(k: String, depth: int = 0) -> Array:
	if k.begins_with("dish_") and DISHES.has(k.substr(5)):
		var dk: String = k.substr(5)
		if DISH_ICON.has(dk): return [String(DISH_ICON[dk][0]), DISH_ICON[dk][1]]
		var need: Dictionary = DISHES[dk].need
		if depth < 3:
			for nk in need:
				var sub: Array = item_icon(String(nk), depth + 1)
				if icon_ok(String(sub[0])): return [String(sub[0]), sub[1], true]
	if PRODUCT_ICON.has(k): return [String(PRODUCT_ICON[k][0]), PRODUCT_ICON[k][1]]
	# silver and gold quality: the same picture as the plain one
	if (k.ends_with("_s") or k.ends_with("_g")) and depth < 3: return item_icon(k.substr(0, k.length() - 2), depth + 1)
	var ic := "f_i_" + k
	if FORAGE.has(k): ic = String(FORAGE[k].icon)
	if ITEM_ICON.has(k): ic = String(ITEM_ICON[k])
	if k.begins_with("roe_"): ic = "f_i_roe"
	elif k.begins_with("aged_roe_"): ic = "f_i_aroe"
	if icon_ok(ic) or depth >= 3: return [ic, Color.WHITE]
	# machine goods (jam, juice, flour...) and anything named after what it was made from
	for m in MACHINES.values():
		if k.begins_with(String(m.pre)):
			var made: Array = item_icon(k.substr(String(m.pre).length()), depth + 1)
			if icon_ok(String(made[0])): return made
	return [ic, Color.WHITE]

# ---- moving stacks on the inventory screen
func pack_pick(i: int, half: bool = false) -> bool:
	var p := pack()
	if not held.is_empty() or i < 0 or i >= pack_open() or String(p[i].id) == "": return false
	var n: int = int(p[i].n)
	var take: int = n if not half or n < 2 else (n + 1) / 2
	held = {"id": String(p[i].id), "n": take, "from": i}
	p[i].n = n - take
	if int(p[i].n) <= 0: p[i] = {"id": "", "n": 0}
	return true

# puts the held stack down: lands, merges, or swaps with what's there
func pack_put(i: int) -> bool:
	var p := pack()
	if held.is_empty() or i < 0 or i >= pack_open(): return false
	var e: Dictionary = p[i]
	if String(e.id) == "":
		p[i] = {"id": held.id, "n": held.n}; held = {}
	elif String(e.id) == String(held.id) and stackable(String(e.id)):
		var put: int = mini(int(held.n), STACK - int(e.n))
		e.n = int(e.n) + put; held.n = int(held.n) - put
		if int(held.n) <= 0: held = {}
	else:
		var was := {"id": e.id, "n": e.n}
		p[i] = {"id": held.id, "n": held.n}
		held = {"id": was.id, "n": was.n, "from": i}
	return true

# one at a time while holding: put one down on a slot, or take one back from it
func pack_put_one(i: int) -> bool:
	var p := pack()
	if held.is_empty() or i < 0 or i >= pack_open(): return false
	var e: Dictionary = p[i]
	if String(e.id) == "": p[i] = {"id": held.id, "n": 1}
	elif String(e.id) == String(held.id) and stackable(String(e.id)) and int(e.n) < STACK: e.n = int(e.n) + 1
	else: return false
	held.n = int(held.n) - 1
	if int(held.n) <= 0: held = {}
	return true

func pack_take_one(i: int) -> bool:
	var p := pack()
	if i < 0 or i >= pack_open(): return false
	var e: Dictionary = p[i]
	if String(e.id) == "" or not stackable(String(e.id)): return false
	if not held.is_empty() and (String(held.id) != String(e.id) or int(held.n) >= STACK): return false
	if held.is_empty(): held = {"id": e.id, "n": 0, "from": i}
	held.n = int(held.n) + 1; e.n = int(e.n) - 1
	if int(e.n) <= 0: p[i] = {"id": "", "n": 0}
	return true

# closing the screen with something held: back where it came from, else wherever it fits
func pack_return_held() -> void:
	if held.is_empty(): return
	var h := held
	held = {}
	var p := pack()
	var fr: int = int(h.get("from", -1))
	if fr >= 0 and fr < pack_open() and String(p[fr].id) == "":
		p[fr] = {"id": h.id, "n": h.n}; return
	var over: int = pack_place(String(h.id), int(h.n))
	if over > 0 and stackable(String(h.id)):
		ledger_set(String(h.id), ledger(String(h.id)) - over); spill.append({"id": h.id, "n": over})

# destroys the held stack (tools and weapons can't be thrown away)
func pack_trash() -> String:
	if held.is_empty(): return ""
	if not stackable(String(held.id)): return "You can't throw away your %s." % pack_name(String(held.id)).to_lower()
	var nm := pack_name(String(held.id))
	var n: int = int(held.n)
	ledger_set(String(held.id), ledger(String(held.id)) - n)
	held = {}
	return "Threw away %d %s." % [n, nm]

# the six Auto-Sort groups, in order
func pack_group(id: String) -> int:
	var k := ns_kind(id)
	if k == "tool" or k == "weapon": return 0
	if k == "seeds": return 1
	var key := ns_key(id)
	if FISH.has(key) or FORAGE.has(key) or CROPS.has(key) or ((key.ends_with("_s") or key.ends_with("_g")) and CROPS.has(key.substr(0, key.length() - 2))): return 2
	if PRODUCTS.has(key) and not (key in RELIC_ORDER or key == "pearl" or key == "geode" or key == "trinket"): return 3
	if key.begins_with("roe_") or key.begins_with("aged_roe_") or HONEYS.has(key) or key.begins_with("honey"): return 3
	for m in MACHINES.values():
		if key.begins_with(String(m.pre)): return 3
	if key.begins_with("dish_") or (item_sell(key) <= 0 and eat_value(key) <= 0): return 5
	if eat_value(key) > 0 and not CROPS.has(key): return 5
	return 4

const SORT_TOOLS := ["t:auto", "w:sword", "w:bow", "w:spear", "w:hammer", "t:hoe", "t:can", "t:sickle", "t:axe", "t:pick", "t:shovel", "t:net", "t:rod"]

# merges part stacks, sorts by group then name, packs everything left from row 1, and keeps the hotbar
# on the item it was on
func pack_sort() -> void:
	pack_return_held()
	var p := pack()
	var cur := String(hb_entry().id)
	var totals := {}
	for i in PACK_MAX:
		var id := String(p[i].id)
		if id == "": continue
		totals[id] = int(totals.get(id, 0)) + int(p[i].n)
	var ids: Array = totals.keys()
	ids.sort_custom(_pack_cmp)
	var out: Array = []
	for id in ids:
		var n: int = int(totals[id])
		if not stackable(id): out.append({"id": id, "n": 1}); continue
		while n > 0:
			var st: int = mini(n, STACK); out.append({"id": id, "n": st}); n -= st
	for i in PACK_MAX: p[i] = out[i] if i < out.size() else {"id": "", "n": 0}
	if cur != "":
		for i in PACK_MAX:
			if String(p[i].id) == cur:
				s.hb_row = i / PACK_ROW; s.hb_sel = i % PACK_ROW; break
	hb_apply()

func _pack_cmp(a: String, b: String) -> bool:
	var ga: int = pack_group(a)
	var gb: int = pack_group(b)
	if ga != gb: return ga < gb
	if ga == 0: return SORT_TOOLS.find(a) < SORT_TOOLS.find(b)
	return pack_name(a) < pack_name(b)

# Marta's fourth row
func pack_buy_row() -> String:
	if pack_rows() >= 4: return "Your backpack is already as big as it gets."
	if int(s.gold) < ROW4_COST: return "A bigger backpack is %dg." % ROW4_COST
	s.gold = int(s.gold) - ROW4_COST
	s.pack_rows = 4
	return "A fourth row in your backpack: 40 slots."

# ---------------------------------------------------------------- gift tastes
# love / like / hate lists hold item ids or categories (jam, juice, fish, forage, butterfly, product, crop)
const TASTES := {
	"ashe": {"love": ["glowcap", "mushroom", "winterroot", "dish_tart"], "like": ["leek", "holly", "juice", "potato"], "hate": ["minnow", "carp", "egg"]},
	"marta": {"love": ["pumpkin", "cream", "jam", "dish_pie"], "like": ["milk", "egg", "turnip", "sweetpea", "duck_egg"], "hate": ["mushroom", "eel", "truffle"]},
	"brann": {"love": ["ember", "eel", "pike", "dish_roast"], "like": ["potato", "juice", "hazelnut", "goat_milk"], "hate": ["dandelion", "sweetpea", "jam", "butterfly"]},
	"wick": {"love": ["glowcap", "truffle", "butterfly", "dish_soup"], "like": ["forage", "leek", "turnip", "wool"], "hate": ["ember", "pike", "ostrich_egg"]},
	"fenn": {"love": ["old_relic", "fossil_antler", "ancient_coin", "amber_shard"], "like": ["glass_orb", "clay_idol", "ember_crystal", "blight_gem", "pearl"], "hate": ["egg", "milk", "wool"]},
	"bree": {"love": ["milk", "goat_milk", "wool", "cheese_milk"], "like": ["egg", "duck_egg", "honey", "carrot", "wheat"], "hate": ["ember", "eel", "pike"]},
	"odo": {"love": ["lobster", "tuna", "dish_fishstew", "lanternfin"], "like": ["sardine", "herring", "mackerel", "squid", "seabass", "salmon", "trout"], "hate": ["honey", "jam", "wool"]},
	"wren": {"love": ["honey", "dish_honeycake", "sweetpea", "butterfly"], "like": ["dandelion", "berry", "jam", "milk", "hazelnut"], "hate": ["ember", "eel", "truffle"]},
	"tolly": {"love": ["goldfin", "salmon", "trout", "dish_fishstew"], "like": ["fish", "pumpkin", "berry", "juice"], "hate": ["wool", "potato", "mushroom"]},
}
const TASTE_PTS := {"love": 16, "like": 8, "neutral": 4, "hate": -6}

func gift_base(id: String) -> String:
	if id.ends_with("_s") or id.ends_with("_g"): id = id.substr(0, id.length() - 2)
	if id.begins_with("jam_"): return "jam"
	if id.begins_with("juice_"): return "juice"
	return id

func gift_cats(id: String) -> Array:
	var b := gift_base(id)
	var out: Array = [b]
	if b.begins_with("bf_"): out.append_array(["butterfly", "forage"])
	elif FORAGE.has(b): out.append("forage")
	elif FISH.has(b): out.append("fish")
	elif PRODUCTS.has(b): out.append("product")
	elif CROPS.has(b): out.append("crop")
	return out

func gift_taste(npc: String, id: String) -> String:
	var t: Dictionary = TASTES.get(npc, {})
	var cats := gift_cats(id)
	for lvl in ["love", "hate", "like"]:
		for k in cats:
			if k in t.get(lvl, []): return lvl
	return "neutral"

func gift_giftable(id: String) -> bool:
	return item_sell(id) > 0 and not id.begins_with("bf_net")

# ---------------------------------------------------------------- heart events and personal requests
# each event plays once, the first time you talk to the villager at that many hearts; "gold" and "seed" are rewards
const HEART_EVENTS := {
	"ashe": [
		{"h": 1, "lines": [["Elder Ashe", "You came. People say they will, and then the farm eats the afternoon."], ["Elder Ashe", "I keep seed for new arrivals. Not charity. An investment at a very poor rate of return."]], "seed": ["turnip", 6]},
		{"h": 4, "lines": [["Elder Ashe", "The night the circles went dark I was younger than you are. We thought it was weather."], ["Elder Ashe", "Three days later the first of them didn't come back up. Nobody called it weather after that."], ["", "He goes quiet for a while, and doesn't seem to want it filled."]], "gold": 140},
		{"h": 10, "lines": [["Elder Ashe", "Sit down. I'm going to tell you the part I leave out."], ["Elder Ashe", "The Calling wasn't something that happened to us. Somebody rang it. One of ours, standing about where you're standing."], ["Elder Ashe", "I've carried that for fifty years, and I'm putting it down now, in your hands, because you're the first person I've trusted to carry it better."], ["", "He gives you the key to the old offering chest. It hasn't been opened since before you were born."]], "gold": 600, "item": ["ancient_coin", 1]},
		{"h": 2, "lines": [["Elder Ashe", "Sit a minute. The circles hum louder when somebody's listening, and I've nobody to listen with."], ["Elder Ashe", "My mother worked these fields before the Descent. She wasn't frightened of the dark down there. Only of us forgetting the light up here."], ["", "Ashe counts out some coins without looking at them."]], "gold": 60},
		{"h": 5, "lines": [["Elder Ashe", "I've had this put by for years. A lantern seed, kept back for whoever woke the circles."], ["Elder Ashe", "Plant it where you feel safest. Not where it'd do most good. That's the whole instruction."]], "seed": ["glowcap", 4]},
		{"h": 8, "lines": [["Elder Ashe", "You listen the way she did. I didn't expect to meet that twice."], ["Elder Ashe", "Whatever's waiting at the bottom, you'll not be meeting it on your own."], ["", "He puts a hand on your shoulder. You stand a bit straighter after."]], "gold": 250}],
	"marta": [
		{"h": 1, "lines": [["Marta Reed", "New face. Good. The regulars have run out of things to say to me."], ["Marta Reed", "Starter pack. Everyone gets one. Pay me back in custom."]], "seed": ["potato", 5]},
		{"h": 4, "lines": [["Marta Reed", "See this ledger? Half of it's money I'll never see again, and I write it down anyway."], ["Marta Reed", "Wick hasn't paid for a thing since the fever year. He doesn't know that I know. Keep that between us."], ["", "She shuts the book before you can read a name."]], "gold": 160},
		{"h": 10, "lines": [["Marta Reed", "I'm getting slower and the stall is getting busier, and only one of those is going to sort itself out."], ["Marta Reed", "So. Half of it's yours. Not a gift, a share. You take a cut of every market day whether you turn up or not."], ["Marta Reed", "Say yes before I think about it properly."]], "gold": 650},
		{"h": 2, "lines": [["Marta Reed", "Be honest. Is the stall too cluttered? Tolly says it looks like a magpie's nest."], ["Marta Reed", "Ha. Well. People find things. That's rather the point."], ["", "She slips you a bit of change off the counter."]], "gold": 50},
		{"h": 5, "lines": [["Marta Reed", "My first harvest here failed. All of it. I sat down and cried into a bucket of dead turnips."], ["Marta Reed", "So when you bring me a good crop, you're not just selling me something. Take these."]], "seed": ["pumpkin", 4]},
		{"h": 8, "lines": [["Marta Reed", "Keep a stall long enough and you learn to read people fast. Took me a week on you."], ["Marta Reed", "I was right, for once. Here, and don't make a thing of it."], ["", "She pushes her best coin purse across the counter."]], "gold": 250}],
	"brann": [
		{"h": 1, "lines": [["Brann the Smith", "You'll want tools that don't fold. Everybody arrives with tools that fold."], ["Brann the Smith", "Take the ore. Bring it back as something, and I'll tell you whether it's any good."]], "ore": 5},
		{"h": 4, "lines": [["Brann the Smith", "The bell cracked on the third toll. My brother was holding the rope."], ["Brann the Smith", "He was eleven. He thought he'd broken the world. He was past thirty before he'd let anybody tell him he hadn't."], ["", "He turns the broken fragment over once and puts it back on the shelf."]], "gold": 150},
		{"h": 10, "lines": [["Brann the Smith", "Hold out your hands. No, properly."], ["Brann the Smith", "I recast it. The bell. Not all of it, I'm not mad. Enough of it to ring."], ["Brann the Smith", "When you're down there and it goes quiet, ring that. Somebody up here will hear it, and that somebody is me."]], "gold": 500, "ore": 15},
		{"h": 2, "lines": [["Brann the Smith", "Hm. You hold a hammer like it owes you money."], ["Brann the Smith", "Good. Steel respects that."], ["", "He tosses a few coins at you without warning. You catch most of them."]], "gold": 70},
		{"h": 5, "lines": [["Brann the Smith", "My father forged the bell in the old temple. It cracked the day the circles went dark."], ["Brann the Smith", "I kept the broken bit. Reminds me what I'm for. Take these, they're no use to me."]], "seed": ["ember", 4]},
		{"h": 8, "lines": [["Brann the Smith", "Here. It's not a blade, but it's made the same way."], ["Brann the Smith", "Don't look at me like that. Take it and go."], ["", "The pouch is heavier than it has any right to be."]], "gold": 300}],
	"wick": [
		{"h": 1, "lines": [["Wick", "Oh - hello. Sorry. I was counting petals and now I've lost the count, which is fine, it's a hobby."], ["Wick", "Here, take these. They like poor soil, which is most of what you've inherited."]], "seed": ["glowcap", 4]},
		{"h": 4, "lines": [["Wick", "Everyone assumes a herbalist is calm. I'm not calm. I'm extremely not calm, I'm only quiet about it."], ["Wick", "Plants don't mind. That's the entire appeal, honestly."], ["", "He laughs at himself, which somehow makes it better rather than worse."]], "gold": 130},
		{"h": 10, "lines": [["Wick", "Right. I've been watching how you sleep. That came out wrong. I've been watching how badly you sleep."], ["Wick", "Valerian, hop, a little of the glowcap. Steep it and stop arguing. You'll wake up with more in you, every day, for good."], ["Wick", "That was me being brave at you. I'm going to go and lie down now."]], "en": 8, "gold": 200},
		{"h": 2, "lines": [["Wick", "Did you know the butterflies only come out when the herbs are flowering? Everything's hitched to everything."], ["Wick", "Sorry. I talk when I'm nervous. You're not making me nervous, that's just the baseline."], ["", "He presses a small packet of coins on you and won't take it back."]], "gold": 60},
		{"h": 5, "lines": [["Wick", "I sat up with a fever once and the mushrooms on the sill were glowing. I decided that night I'd learn to mend people."], ["Wick", "These are from that same window. Don't ask me why that matters to me, I couldn't tell you."]], "seed": ["glowcap", 5]},
		{"h": 8, "lines": [["Wick", "You've mended more than the farm, you know."], ["Wick", "That's all I wanted to say. I rehearsed it and everything."], ["", "He hands over the herb money and looks at the floor."]], "gold": 280}],
	"fenn": [
		{"h": 1, "lines": [["Fenn", "A visitor! Don't feel you've to look at anything. Most people don't."], ["Fenn", "Take a few of these. Sunflowers. The only thing I've ever grown that lived."]], "seed": ["sunflower", 4]},
		{"h": 4, "lines": [["Fenn", "Forty years and eight relics. People hear that and think I've wasted a life."], ["Fenn", "Eight things that would otherwise still be under a hedge. I think that's eight more than nothing."], ["", "He straightens a label that was already straight."]], "gold": 170},
		{"h": 10, "lines": [["Fenn", "I've made a decision, and I'd like you not to talk me out of it."], ["Fenn", "The museum goes to you. Not today - I'm not dead, don't look at me like that. But it's written down now."], ["Fenn", "Every case, the fund, and the dreadful kettle. Somebody has to keep finding things, and it was never going to be a committee."]], "gold": 700, "item": ["old_relic", 1]},
		{"h": 2, "lines": [["Fenn", "A small thanks for the company. Collectors are lonely people and I'm no exception."], ["", "He takes a few coins out of the donation jar, which is mostly his own money anyway."]], "gold": 70},
		{"h": 5, "lines": [["Fenn", "Take these. A traveller left them with me years back and I never found a use."], ["Fenn", "Everything here's waiting to be useful to somebody. Including me."]], "seed": ["sunflower", 6]},
		{"h": 8, "lines": [["Fenn", "You've been the best friend this museum's had, and it's had forty years to find one."], ["Fenn", "The curator's fund exists for exactly this and has never once been spent."], ["", "He counts it out twice, to be certain."]], "gold": 320}],
	"bree": [
		{"h": 1, "lines": [["Bree", "Mind the goat. She has opinions, and she'll share them."], ["Bree", "Feed seed, on the house. Growing your own is cheaper than buying mine, and I'll still be here on the days you can't be bothered."]], "seed": ["wheat", 6]},
		{"h": 4, "lines": [["Bree", "They all come from somewhere. The old grey one was left tied to the gate in the rain."], ["Bree", "I stopped asking years ago. They turn up, I make room. That's the whole system."], ["", "Something small is asleep in her coat pocket and she doesn't mention it."]], "gold": 150},
		{"h": 10, "lines": [["Bree", "I've taken your name off the list."], ["Bree", "The waiting list, for the good ones. You aren't on it any more because you don't need to be. You come and take whoever needs you."], ["Bree", "Any of them, any time. That isn't a discount, it's a standing arrangement."]], "gold": 550},
		{"h": 2, "lines": [["Bree", "Here. Treat money. Spend it on whoever you like, though the companions would prefer it was them."], ["", "She pats your hand and the coins are already in it."]], "gold": 60},
		{"h": 5, "lines": [["Bree", "A friend up in the hills sends me these every year and I've never once got round to planting them."], ["Bree", "Somewhere sunny. She'll ask."]], "seed": ["wheat", 8]},
		{"h": 8, "lines": [["Bree", "This place feels alive again and I know exactly when that started."], ["Bree", "That's from every animal on the list. They clubbed together. I helped."], ["", "The little bag is surprisingly heavy."]], "gold": 300}],
	"odo": [
		{"h": 1, "lines": [["Odo", "Mind the boards on the left. They lie about how solid they are."], ["Odo", "Here. Salt potatoes. They grow where nothing else will even have a go."]], "seed": ["potato", 5]},
		{"h": 4, "lines": [["Odo", "Forty-one years on that water, and it never once gave me a straight answer."], ["Odo", "Took her in the end, and still I go out on it. Explain that to me, because I can't."], ["", "He coils a rope he has already coiled."]], "gold": 150},
		{"h": 10, "lines": [["Odo", "The ferry is yours whenever you want it. No fare, no notice, and no questions about where."], ["Odo", "And there's a second thing, and then I'm done talking for the year."], ["Odo", "I've been going out on my own since she went. I'd rather not, some days. If you were ever free on those days, I wouldn't say no."]], "gold": 520, "item": ["pearl", 1]},
		{"h": 2, "lines": [["Odo", "Take it. My father reckoned a coin spent on a good neighbour comes back in with the tide."], ["Odo", "He was wrong about most things, but not that."], ["", "He presses a few coins into your hand."]], "gold": 70},
		{"h": 5, "lines": [["Odo", "The sea gives and the sea takes. These are from a salt-garden my wife kept."], ["Odo", "Hardy things. They had to be."]], "seed": ["potato", 6]},
		{"h": 8, "lines": [["Odo", "You mended my ferry and you mended me, and I'll only be saying this the once."], ["Odo", "Right. That's done. Don't look at me."], ["", "He hands over a heavy purse and goes to check a rope that doesn't need checking."]], "gold": 300}],
	"wren": [
		{"h": 1, "lines": [["Wren the Beekeeper", "Walk slowly and they'll decide you're furniture. Furniture is the goal."], ["Wren the Beekeeper", "Clover seed. Plant it anywhere. They'll find it before you've finished washing your hands."]], "seed": ["turnip", 5]},
		{"h": 4, "lines": [["Wren the Beekeeper", "A hive knows before I do. Rain, frost, a bad year coming - they go quiet, and I start worrying."], ["Wren the Beekeeper", "They went quiet the week before you arrived. I've been trying to work out what that meant ever since."], ["", "She looks at the hives, then at you, and decides not to finish the thought."]], "gold": 160},
		{"h": 10, "lines": [["Wren the Beekeeper", "The old queen is failing, and I've been splitting her line all season."], ["Wren the Beekeeper", "This is the best of what came off her. My grandmother's bees, four generations on, and I'm giving them to you rather than keeping them."], ["Wren the Beekeeper", "Don't thank me. Just don't let the line stop."]], "gold": 450, "item": ["honey_heather", 3]},
		{"h": 2, "lines": [["Wren the Beekeeper", "Hold still. There. A bee on your shoulder means you're being considered."], ["Wren the Beekeeper", "Don't flap. Considered is good."], ["", "She presses a coin into your hand, still watching the bee."]], "gold": 60},
		{"h": 5, "lines": [["Wren the Beekeeper", "My grandmother kept bees on the hill where the Forge sits now. She said they left the day of the Calling."], ["Wren the Beekeeper", "I've found that queen's line again, after all this. I want you to have some."]], "seed": ["pumpkin", 5]},
		{"h": 8, "lines": [["Wren the Beekeeper", "You're good for the glade. The bees say so, and they're never wrong about weather or people."], ["Wren the Beekeeper", "First honey of the year. Don't sell it on the same day I give it to you, I'll know."], ["", "The jar is worth a great deal more than she lets on."]], "gold": 250}],
	"tolly": [
		{"h": 1, "lines": [["Tolly the Diver", "You're the farm, then. I've heard three versions of you already, and not one of them had the hat right."], ["Tolly the Diver", "Bait seed. Grows by water, and the fish go daft for it. Don't ask me how I know."]], "seed": ["potato", 5]},
		{"h": 4, "lines": [["Tolly the Diver", "I've been down to the second shelf at the deep pool. Nobody's ever been to the third."], ["Tolly the Diver", "There's light coming up out of it. Not reflected. Coming up."], ["", "He says it lightly, the way people do with the things that actually frighten them."]], "gold": 150},
		{"h": 10, "lines": [["Tolly the Diver", "I went to the third shelf. On my own, which was stupid, and I won't be doing it again."], ["Tolly the Diver", "There's a door down there. Worked stone, under forty feet of water, older than anything in the cases at the museum."], ["Tolly the Diver", "I'm telling you and nobody else, because you're the only one who would go and look instead of telling me to sit down."]], "gold": 500, "item": ["goldfin", 1]},
		{"h": 2, "lines": [["Tolly the Diver", "I once swore blind a goldfin looked me in the eye and laughed."], ["Tolly the Diver", "Fish are cleverer than they let on. That one certainly was."], ["", "He flicks you a coin for listening, which nobody usually does."]], "gold": 60},
		{"h": 5, "lines": [["Tolly the Diver", "The deep pool glows at midnight. I've never told a soul that, and now I've told you."], ["Tolly the Diver", "Take these. They do well near water."]], "seed": ["potato", 6]},
		{"h": 8, "lines": [["Tolly the Diver", "You're the first person who's never once asked me to stop going on about fish."], ["Tolly the Diver", "That's a low bar and you cleared it for two years running."], ["", "He hands you a pouch. It's damp. Everything of his is damp."]], "gold": 300}]}

# a chain of requests per villager: bring "n" of "item" (any quality), once each, unlocked in order by hearts
const REQUESTS := {
	"ashe": [{"h": 1, "item": "turnip", "n": 3, "text": "The offering bowl at the circles is empty. Could you bring three turnips?", "gold": 60, "pts": 10}, {"h": 4, "item": "mushroom", "n": 2, "text": "I need two wild mushrooms for the temple tea.", "gold": 120, "pts": 12}],
	"marta": [{"h": 1, "item": "potato", "n": 3, "text": "I'm short on potatoes for the stew. Three, if you can.", "gold": 60, "pts": 10}, {"h": 4, "item": "cream", "n": 1, "text": "A customer's after cream and I've none. Could you bring one?", "gold": 140, "pts": 12}],
	"brann": [{"h": 1, "item": "ember", "n": 2, "text": "Ember fruit makes a good quench. Two, if you've got them.", "gold": 80, "pts": 10}, {"h": 4, "item": "pike", "n": 1, "text": "I've a craving for pike. Catch me one?", "gold": 150, "pts": 12}],
	"wick": [{"h": 1, "item": "leek", "n": 2, "text": "Two wild leeks for a poultice. They grow in spring.", "gold": 60, "pts": 10}, {"h": 4, "item": "bf_monarch", "n": 1, "text": "A monarch butterfly for my notes. Only one!", "gold": 150, "pts": 12}],
	"fenn": [{"h": 1, "item": "geode", "n": 2, "text": "Two geodes, if the rocks are feeling generous. I can tell a good one by the sound, but not without one in my hand.", "gold": 90, "pts": 10}, {"h": 4, "item": "pearl", "n": 1, "text": "A pearl. For the sea case. I have an empty velvet cushion that is very patient.", "gold": 380, "pts": 14}],
	"bree": [{"h": 1, "item": "egg", "n": 4, "text": "The parrot is off its food. Four eggs, scrambled, might fix the mood.", "gold": 60, "pts": 10}, {"h": 4, "item": "milk", "n": 2, "text": "Kitten wants warm milk and I've run dry. Two bottles, please.", "gold": 150, "pts": 12}],
	"odo": [{"h": 1, "item": "sardine", "n": 4, "text": "Supper is thin tonight. Four sardines from the pier would fix that.", "gold": 70, "pts": 10}, {"h": 4, "item": "squid", "n": 2, "text": "Two squid for the bait barrel. The big ones won't look at anything less.", "gold": 190, "pts": 12}],
	"wren": [{"h": 1, "item": "dandelion", "n": 3, "text": "The clover is thin this week. Could you find me three dandelions for the hive meadow?", "gold": 60, "pts": 10}, {"h": 4, "item": "honey", "n": 2, "text": "Two jars of honey for the village stall. I've none of my own left, which is embarrassing.", "gold": 160, "pts": 12}],
	"tolly": [{"h": 1, "item": "perch", "n": 2, "text": "Two perch for bait trading. Can you spare them?", "gold": 60, "pts": 10}, {"h": 4, "item": "salmon", "n": 1, "text": "Bring me a salmon and I'll tell you where the big ones sit.", "gold": 150, "pts": 12}]}

func req_step(id: String) -> int:
	return int(s.get("req", {}).get(id, 0))

func req_current(id: String) -> Dictionary:
	var lst: Array = REQUESTS.get(id, [])
	var i := req_step(id)
	if i >= lst.size(): return {}
	return lst[i]

func crops_of(item: String) -> int:
	var t := int(s.crops.get(item, 0))
	return t + int(s.crops.get(item + "_s", 0)) + int(s.crops.get(item + "_g", 0))

func take_any(item: String, n: int) -> void:
	for suf in ["", "_s", "_g"]:
		while n > 0 and inv_take("crops", item + suf): n -= 1

# ---------------------------------------------------------------- kitchen, workbench and storage chest
# dishes live in the crops dict as "dish_<id>"; "unlock" is [villager, hearts]
# The kitchen. "unlock" is [villager, hearts]; "lvl" is [skill, level]; a dish with neither is
# known from the start. Energy and price both climb with how much trouble the dish is.
const DISHES := {
	# the plain ones, known from day one
	"stew": {"n": "Hearty stew", "need": {"potato": 1, "turnip": 1}, "en": 70, "sell": 90},
	"mash": {"n": "Buttered mash", "need": {"potato": 2, "milk": 1}, "en": 75, "sell": 95},
	"eggs": {"n": "Fried eggs and leek", "need": {"egg": 2, "leek": 1}, "en": 60, "sell": 80},
	"salad": {"n": "Spring salad", "need": {"dandelion": 1, "cucumber": 1, "sweetpea": 1}, "en": 45, "sell": 75},
	# villagers teach you the rest
	"pie": {"n": "Pumpkin pie", "need": {"pumpkin": 1, "egg": 1}, "en": 90, "sell": 160, "unlock": ["marta", 2]},
	"soup": {"n": "Glowcap soup", "need": {"glowcap": 1, "milk": 1}, "en": 100, "sell": 150, "unlock": ["wick", 2]},
	"fishstew": {"n": "Fisherman's stew", "need": {"perch": 1, "potato": 1}, "en": 80, "sell": 110, "unlock": ["tolly", 2]},
	"roast": {"n": "Ember roast", "need": {"ember": 2}, "en": 60, "sell": 120, "unlock": ["brann", 2]},
	"honeycake": {"n": "Honey cake", "need": {"honey_clover": 1, "egg": 1}, "en": 95, "sell": 170, "unlock": ["wren", 2]},
	"tart": {"n": "Berry tart", "need": {"berry": 3, "egg": 1}, "en": 55, "sell": 85, "unlock": ["ashe", 2]},
	"bread": {"n": "Hearth loaf", "need": {"flour_wheat": 1, "milk": 1}, "en": 85, "sell": 125, "unlock": ["marta", 4]},
	"chowder": {"n": "Harbour chowder", "need": {"crab": 1, "potato": 1, "milk": 1}, "en": 120, "sell": 230, "unlock": ["odo", 3]},
	"gratin": {"n": "Cauliflower gratin", "need": {"cauliflower": 1, "cheese_milk": 1}, "en": 115, "sell": 240, "unlock": ["marta", 6]},
	"relish": {"n": "Chilli relish", "need": {"chili": 2, "cucumber": 1}, "en": 50, "sell": 140, "unlock": ["brann", 4]},
	"smoked": {"n": "Smoked eel", "need": {"eel": 1, "winterroot": 1}, "en": 130, "sell": 260, "unlock": ["tolly", 5]},
	"tea": {"n": "Orchard mint tea", "need": {"orchardmint": 2, "honey_meadow": 1}, "en": 70, "sell": 150, "unlock": ["wick", 4]},
	"crumble": {"n": "Crab apple crumble", "need": {"crabapple": 3, "flour_wheat": 1}, "en": 100, "sell": 190, "unlock": ["bree", 3]},
	"terrine": {"n": "Fen terrine", "need": {"marshcap": 1, "bogbean": 1, "egg": 1}, "en": 140, "sell": 300, "unlock": ["fenn", 4]},
	# these you work out yourself, once you are good enough at something
	"skewers": {"n": "Grilled skewers", "need": {"mushroom": 2, "hazelnut": 1}, "en": 90, "sell": 160, "lvl": ["forage", 4]},
	"quincepot": {"n": "Quince in honey", "need": {"quince": 1, "honey_heather": 1}, "en": 125, "sell": 330, "lvl": ["forage", 7]},
	"platter": {"n": "Fisherman's platter", "need": {"seabass": 1, "squid": 1, "chili": 1}, "en": 150, "sell": 340, "lvl": ["fish", 6]},
	"ration": {"n": "Miner's ration", "need": {"cheese_milk": 1, "ember": 1, "wheat": 2}, "en": 160, "sell": 280, "lvl": ["mine", 5]},
	"feast": {"n": "Lantern feast", "need": {"truffle": 1, "lanternfin": 1, "flour_wheat": 2, "cheese_milk": 1}, "en": 220, "sell": 900, "lvl": ["combat", 8]}}

func dish_unlocked(k: String) -> bool:
	var lv: Array = DISHES[k].get("lvl", [])
	if not lv.is_empty(): return skill(String(lv[0])) >= int(lv[1])
	var u: Array = DISHES[k].get("unlock", [])
	return u.is_empty() or hearts(String(u[0])) >= int(u[1])

# how a locked recipe explains itself on the kitchen list
func dish_why(k: String) -> String:
	var lv: Array = DISHES[k].get("lvl", [])
	if not lv.is_empty(): return "%s level %d" % [SKILL_N[String(lv[0])], int(lv[1])]
	var u: Array = DISHES[k].get("unlock", [])
	if u.is_empty(): return ""
	var nm: String = "Dani" if String(u[0]) == "dani" else String(NPCS[String(u[0])].n)
	return "%d hearts with %s" % [int(u[1]), nm]

func dish_can_cook(k: String) -> bool:
	for it in DISHES[k].need:
		if crops_of(it) < int(DISHES[k].need[it]): return false
	return true

func dish_cook(k: String) -> String:
	if dish_unlocked(k) and dish_can_cook(k): stat_add("cooked")
	if not dish_unlocked(k): return "You haven't learned that recipe yet."
	if not dish_can_cook(k): return "Missing ingredients."
	for it in DISHES[k].need: take_any(it, int(DISHES[k].need[it]))
	inv_add("crops", "dish_" + k)
	xp_add("farm", 3)
	return "Cooked %s." % DISHES[k].n

func chest_cap() -> int:
	return 30 + 30 * int(s.get("chest_up", 0)) + (VAULT_CHEST if flag_get("vault_done") else 0)

# v0.54: the chest is slots too. Each slot holds a stack of up to STACK of one thing, so a big pile can take
# several; chest_cap() is the number of slots (30, +30 an upgrade, +60 from the vault strongroom).
func chest_used() -> int:
	var u := 0
	var ch: Dictionary = s.get("chest", {})
	for k in ch: u += int(ceil(float(int(ch[k])) / float(STACK)))
	return u

# how many more of this the chest can take: the free slots, plus the top-up room in its last part-stack
func chest_room(id: String) -> int:
	var ch: Dictionary = s.get("chest", {})
	var part := 0
	if ch.has(id) and int(ch[id]) % STACK != 0: part = STACK - int(ch[id]) % STACK
	return maxi(0, chest_cap() - chest_used()) * STACK + part

func chest_put(id: String, n: int = -1) -> String:
	var ch: Dictionary = s.get("chest", {})
	var have := int(s.crops.get(id, 0))
	if have <= 0: return "You have none."
	var mv: int = mini(have if n < 0 else mini(n, have), chest_room(id))
	if mv <= 0: return "The chest is full."
	inv_take("crops", id, mv)
	ch[id] = int(ch.get(id, 0)) + mv
	s.chest = ch
	return "Stored %d %s.%s" % [mv, item_name(id), "  The chest is full." if mv < have and n < 0 else ""]

func chest_get(id: String) -> String:
	var ch: Dictionary = s.get("chest", {})
	var n := int(ch.get(id, 0))
	if n <= 0: return "Nothing there."
	var take: int = mini(n, pack_room("c:" + id))
	if take <= 0: return "Your backpack is full."
	if take >= n: ch.erase(id)
	else: ch[id] = n - take
	s.chest = ch
	inv_add("crops", id, take)
	return "Took %d %s.%s" % [take, item_name(id), "  Your backpack is full; the rest stays in the chest." if take < n else ""]

# quick stack: everything you carry that the chest already holds goes in, as far as there is room
func chest_quick_stack() -> String:
	var ch: Dictionary = s.get("chest", {})
	var moved := 0
	for k in s.crops.keys():
		var have: int = int(s.crops[k])
		if have <= 0 or not ch.has(k): continue
		var mv: int = mini(have, chest_room(k))
		if mv <= 0: continue
		inv_take("crops", k, mv)
		ch[k] = int(ch[k]) + mv
		moved += mv
	s.chest = ch
	return "Quick stacked %d items." % moved if moved > 0 else "Nothing you carry is in the chest yet."

# ---------------------------------------------------------------- missions (the Lanternrest Chronicles)
# kind: stat (counter >= goal), flag, depth (deepest mine floor), friends (villagers at >= goal hearts, need = count), circles (awake elements)
const MISSIONS := [
	{"id": "m_harvest", "n": "First Harvest", "d": "Marta says anyone can buy a farm. Bring in 10 crops and she'll believe you're a farmer.", "kind": "stat", "key": "harvest", "goal": 10, "gold": 80},
	{"id": "m_fish", "n": "Pond Patience", "d": "Tolly's lent you his second-best pond. Land 5 fish and he'll stop watching.", "kind": "stat", "key": "fish", "goal": 5, "gold": 80},
	{"id": "m_gift", "n": "Good Neighbour", "d": "Nobody here will ask you for anything. Give 3 presents and see what happens.", "kind": "stat", "key": "gifts", "goal": 3, "gold": 100},
	{"id": "m_cook", "n": "Hearth and Home", "d": "There's a stove in the house and it hasn't been lit since Aldric. Cook 3 meals on it.", "kind": "stat", "key": "cooked", "goal": 3, "gold": 100},
	{"id": "m_help", "n": "Lend a Hand", "d": "People have started saying \"ask the new one\". Finish 2 villagers' requests.", "kind": "stat", "key": "requests", "goal": 2, "gold": 120},
	{"id": "m_wake", "n": "The Hum in the East", "d": "Something's humming, away to the east. Find the Ember circle in the Lost Temple, and stand in it.", "kind": "circles", "goal": 1, "gold": 150},
	{"id": "m_mine5", "n": "Into the Dark", "d": "The miners gave up on the Old Mine at floor 5, and won't say why. Get that far.", "kind": "depth", "goal": 5, "gold": 200, "need": "ch1"},
	{"id": "m_guard", "n": "The First Guardian", "d": "Every tenth floor of the mine, there's something that thinks it lives there. Beat one.", "kind": "stat", "key": "guardians", "goal": 1, "gold": 400, "ore": 10, "need": "ch1"},
	{"id": "m_friends", "n": "Three Hearts", "d": "A farm's only somewhere to come home from. Get 3 villagers to 3 hearts.", "kind": "friends", "goal": 3, "hearts": 3, "gold": 300},
	{"id": "m_four", "n": "Four Voices", "d": "Ember's awake, and the other three can hear it. Wake all four circles.", "kind": "circles", "goal": 4, "gold": 500, "need": "ch1"},
	{"id": "m_places", "n": "Cartographer of the Deep", "d": "The miners' map stops at the first bend. Find 10 named places down the mine.", "kind": "stat", "key": "mine_places", "goal": 10, "gold": 300, "need": "ch1"},
	{"id": "m_eggs", "n": "Collector of Oddities", "d": "People have left odd things down that mine. Find 5 of them.", "kind": "stat", "key": "eggs", "goal": 5, "gold": 350, "need": "ch1"},
	{"id": "m_hb1", "n": "Salt on the Wind", "d": "There's salt on the wind and nobody'll say where from. Go south, past the Cinder Stair, and find the harbour.", "kind": "flag", "key": "harbour_found", "gold": 120, "need": "ch1"},
	{"id": "m_hb2", "n": "Sea Fisher", "d": "Odo says pond fish are only practice. Land 8 out of the sea.", "kind": "stat", "key": "seafish", "goal": 8, "gold": 300, "need": "ch1"},
	{"id": "m_hb3", "n": "Mend the Ferry", "d": "The ferry's not gone anywhere for years, and nor has Odo. Pay for the mending (400g).", "kind": "flag", "key": "ferry_fix", "gold": 200, "need": "ch1"},
	{"id": "m_hb4", "n": "Light the Harbour Lantern", "d": "There's a lantern out on the isle that's been dark since the Calling. Sail over and light it.", "kind": "flag", "key": "lantern_lit", "gold": 900, "need": "ch1"},
	{"id": "m_mus1", "n": "Curator's Friend", "d": "Fenn has eight pedestals and nothing on them. Give the museum 4 finds.", "kind": "stat", "key": "donated", "goal": 4, "gold": 300, "need": "ch1"},
	{"id": "m_mus2", "n": "Complete Collection", "d": "A full museum has eight things in it. Fenn's counted the pedestals. Give him all 8 finds.", "kind": "stat", "key": "donated", "goal": 8, "gold": 900, "need": "ch1"},
	{"id": "m_crow", "n": "Crow Wardens", "d": "The crows have noticed you. Put a scarecrow on your field.", "kind": "flag", "key": "scarecrow_placed", "gold": 120, "need": "ch1"},
	{"id": "m_art", "n": "Artisan", "d": "Marta buys turnips. She'll fight people for jam. Make 10 things in jars, kegs, mills, looms or presses.", "kind": "stat", "key": "artisan", "goal": 10, "gold": 400, "need": "ch1"},
	{"id": "m_jobs", "n": "Odd Jobber", "d": "There's always something pinned to the Help Wanted board. Take 5 of the odd jobs.", "kind": "stat", "key": "odd_jobs", "goal": 5, "gold": 250},
	{"id": "m_cart", "n": "End of the Line", "d": "It's a long walk home with ore in your pockets. Put in 2 mine cart stops.", "kind": "stat", "key": "cart_stops", "goal": 2, "gold": 200},
	{"id": "m_guild1", "n": "Guild Member", "d": "Pip won't put your name in the big book for nothing. Finish 3 Guild contracts.", "kind": "stat", "key": "contracts", "goal": 3, "gold": 220, "need": "ch1"},
	{"id": "m_guild2", "n": "Silver Badge", "d": "There's one silver badge left in the drawer. Finish 15 Guild contracts.", "kind": "stat", "key": "contracts", "goal": 15, "gold": 700, "need": "ch1"},
	{"id": "m_c2marta", "n": "Quiet Hearth: Marta", "d": "Marta's been burning the same pie for weeks and blaming the oven. Bring her a Pumpkin pie (3 hearts).", "kind": "flag", "key": "c2_marta", "gold": 150, "need": "ch1"},
	{"id": "m_c2wick", "n": "Quiet Hearth: Wick", "d": "There's a sandwich on Wick's bench. It's been there since Tuesday. Bring him Glowcap soup (3 hearts).", "kind": "flag", "key": "c2_wick", "gold": 150, "need": "ch1"},
	{"id": "m_c2tolly", "n": "Quiet Hearth: Tolly", "d": "Tolly still gets two bowls down off the shelf. Bring him a Fisherman's stew (3 hearts).", "kind": "flag", "key": "c2_tolly", "gold": 150, "need": "ch1"},
	{"id": "m_c2brann", "n": "Quiet Hearth: Brann", "d": "The forge doesn't stop for dinner, so nor does Brann. Bring him an Ember roast (3 hearts).", "kind": "flag", "key": "c2_brann", "gold": 150, "need": "ch1"},
	{"id": "m_c2ashe", "n": "Quiet Hearth: Ashe", "d": "Ashe looks in at Marta's window every day, says no to himself, and walks on. Bring him a Berry tart (3 hearts).", "kind": "flag", "key": "c2_ashe", "gold": 150, "need": "ch1"},
	{"id": "m_feast", "n": "The Quiet Hearth", "d": "That's five people eating on their own on the same evening. Ask Ashe to host a feast, on the Lantern Fair.", "kind": "flag", "key": "c2_feast", "gold": 800, "need": "ch1"},
	{"id": "m_pet", "n": "A Friend at Heel", "d": "Something at the stable has decided it's yours. Go and ask Bree which.", "kind": "stat", "key": "companions", "goal": 1, "gold": 120, "need": "ch1"},
	{"id": "m_glade", "n": "Greenwood Glade", "d": "Wren goes into the trees west of your farm, and comes out smelling of honey. Find out where.", "kind": "flag", "key": "glade_found", "gold": 100, "need": "ch1"},
	{"id": "m_honey", "n": "Bee Friend", "d": "Wren says bees can tell if you're only there for the honey. Bring in 10.", "kind": "stat", "key": "honey", "goal": 10, "gold": 300, "need": "ch1"},
	{"id": "m_fest", "n": "Festival Goer", "d": "There's one on the 11th of every season, and they always save you a place. Go to 4 festivals.", "kind": "stat", "key": "festivals", "goal": 4, "gold": 400, "need": "ch1"},
	{"id": "m_c3a", "n": "Ashes Underfoot", "d": "The burnt road below the village is where they all walked down. Nobody uses it. Walk it.", "kind": "flag", "key": "cinder_seen", "gold": 150, "need": "ch1"},
	{"id": "m_c3b", "n": "Four Flames", "d": "There are four dead braziers on the Cinder Stair, one for each circle. Light them.", "kind": "stat", "key": "braziers", "goal": 4, "gold": 500, "need": "ch1"},
	{"id": "m_c3c", "n": "The Forge Ruins", "d": "There's a door above the Descent gate, and it's been sealed from the outside. Open it.", "kind": "flag", "key": "c3_done", "gold": 800, "need": "ch1"},
	{"id": "m_cellar", "n": "What Is Under the House?", "d": "One of your floorboards sounds different.", "kind": "flag", "key": "cellar_found", "gold": 150, "secret": true},
	{"id": "m_moon", "n": "Midnight Fisher", "d": "Something's glowing in the pond at midnight.", "kind": "flag", "key": "moon_pool", "gold": 200, "secret": true},
	{"id": "m_trail", "n": "The Lantern Trail", "d": "Three glints, one after another. Somebody's laid them out.", "kind": "flag", "key": "trail_done", "gold": 100, "secret": true},
	# v3.5: opening up the Long Acre, and what's under it (world_acre.gd, world_under.gd). "after": hidden till that flag's set; "give": seeds
	{"id": "m_land1", "n": "Breaking New Ground", "d": "There's a gate in the trees at the farm's east side. Harvest 25 crops and it'll open for you.", "kind": "flag", "key": "land1", "gold": 150, "give": [["sprinkler", 2]], "gives": "2 sprinklers"},
	{"id": "m_land2", "n": "Stony Piece", "d": "Break the fourteen boulders in the Long Acre's north-east field.", "kind": "bits", "key": "st", "goal": 14, "gold": 200, "after": "land1", "give": [["fert_basic", 12]], "gives": "12 basic fertilizer"},
	{"id": "m_land3", "n": "The Wet Field", "d": "Drain the south-west field: lift the three sluices, one notch, two, then three.", "kind": "acre", "key": "sl", "goal": 3, "gold": 200, "after": "land1", "give": [["fert_retain", 8]], "gives": "8 retaining fertilizer"},
	{"id": "m_land4", "n": "Thorn Piece", "d": "Cut the twelve thorns out of the south-east field. One of them's hiding something.", "kind": "bits", "key": "th", "goal": 12, "gold": 200, "after": "land1", "give": [["fert_quality", 6]], "gives": "6 quality fertilizer"},
	{"id": "m_land5", "n": "As Far as You Can See", "d": "Have a hundred squares of soil tilled at once.", "kind": "plots", "key": "", "goal": 100, "gold": 600, "after": "land1", "give": [["sprinkler", 6]], "gives": "6 sprinklers"},
	{"id": "m_myc1", "n": "Mushroom Miner", "d": "Cut 30 mushrooms in the Underwood. Clumps grow back in three days.", "kind": "stat", "key": "mushrooms", "goal": 30, "gold": 300, "after": "under_seen", "give": [["fert_quality", 6]], "gives": "6 quality fertilizer"},
	{"id": "m_myc2", "n": "The Little Ones Are Only Her Hands", "d": "Make ten swaps with the Old Mother.", "kind": "stat", "key": "mother", "goal": 10, "gold": 300, "after": "mother_met", "give": [["fert_deluxe", 5]], "gives": "5 deluxe fertilizer"},
	{"id": "m_vale", "n": "Where It Never Got Cold", "d": "Find the Winterless.", "kind": "flag", "key": "vale_seen", "gold": 300, "secret": true, "after": "land4"}]

# v3.7: what somebody says when you claim it. The reward comes after
const MISSION_END := {
	"m_harvest": ["Marta Reed", "Ten? Well, you've stopped holding the hoe like a broom. I'll put you down as a farmer."],
	"m_fish": ["Tolly the Diver", "Five. And you put your elbow in it. I never said a thing about elbows. You worked that out."],
	"m_gift": ["Bree the Stablekeeper", "That thing you gave me? I've put it on the shelf. I had to move a trophy."],
	"m_cook": ["", "The kitchen smells of dinner. It takes you a minute to work out why the house feels smaller. It's because it's warm."],
	"m_help": ["Marta Reed", "I heard Wick tell somebody you'd sort it. He didn't say who. He just said, they'll sort it."],
	"m_wake": ["Elder Ashe", "I felt that in my teeth. I'd forgotten I had teeth like that."],
	"m_mine5": ["Garrick", "Five? We used to dare each other to three. What's it like? ...No. Don't tell me."],
	"m_guard": ["Guildmaster Pip", "You came back. I'd a form half filled in. I'll put it in the stove."],
	"m_friends": ["", "You go to buy string, and it takes an hour and a half. Three people stopped you. None of them wanted anything."],
	"m_four": ["Elder Ashe", "All four. It sounds like a kettle, a door, a tree and a very old dog. That's home, that is. That's what it used to sound like."],
	"m_places": ["Fenn the Curator", "You've written \"nice, bit damp\" next to one of these. That's the best survey note I've ever read."],
	"m_eggs": ["Fenn the Curator", "I've no idea what case to put these in. I've labelled it OTHER. It's my favourite case."],
	"m_hb1": ["Odo the Harbour Master", "A visitor. I had a speech. ...It's gone. Mind the ropes."],
	"m_hb2": ["Odo the Harbour Master", "Eight, and you're still dry. Tolly fell in on his second. Ask him. He'll say it was his fourth."],
	"m_hb3": ["Odo the Harbour Master", "She floats! I mean, I knew she'd float. I said she'd float."],
	"m_hb4": ["Odo the Harbour Master", "I kept looking out at where it'd be. Every night, same time. Last night I looked, and it looked back."],
	"m_mus1": ["Fenn the Curator", "Somebody came in. A member of the public. They said, \"Ooh.\" I had to go and stand in the back."],
	"m_mus2": ["Fenn the Curator", "It's full. I've nothing to dust round. I may have to get a second room. I may have to get a hat."],
	"m_crow": ["", "It's got your old coat on. From the road, it looks like you're always out there working. You'll take that."],
	"m_art": ["Marta Reed", "I've had a queue. An actual queue. One of them had brought a chair."],
	"m_jobs": ["Bree the Stablekeeper", "The board's got a gap in it. First time I've ever seen the wood."],
	"m_cart": ["Brann the Smith", "Rode it down to the shop. Didn't need anything. Rode it back."],
	"m_guild1": ["Guildmaster Pip", "There. In ink. That's you. The dog's signed as witness."],
	"m_guild2": ["Guildmaster Pip", "I've polished it. The last one to wear that came back every time. That's all I'll say about it, and it's the best thing I can say."],
	"m_c2marta": ["Marta Reed", "Nutmeg. I've written it down. I've written it down twice, and hidden one."],
	"m_c2wick": ["Wick", "I've had lunch. I'm just telling people. I had lunch."],
	"m_c2tolly": ["Tolly the Diver", "I kept the bones on the side of the bowl. I'll wash it up tomorrow."],
	"m_c2brann": ["Brann the Smith", "Put a second stool in. By the forge. In case."],
	"m_c2ashe": ["Elder Ashe", "I had another. Marta says it's on the house. I said, I'll pay. She said, sit down."],
	"m_feast": ["", "The tables are still out in the morning. Nobody's come to take theirs back."],
	"m_pet": ["Bree the Stablekeeper", "I didn't match you up. I only opened the door. That's all I ever do."],
	"m_glade": ["Wren the Beekeeper", "You found it, then. Good. Shut the gate. There isn't a gate. Shut it anyway."],
	"m_honey": ["Wren the Beekeeper", "Ten, and not one of them's got a grievance. I asked."],
	"m_fest": ["", "That's a whole year. You can't remember which of them you were new at."],
	"m_c3a": ["Elder Ashe", "I don't go down there. I was stood at the top, that night. ...What's it like now? Is there grass?"],
	"m_c3b": ["Odo the Harbour Master", "You can see it from the harbour. It looks like somebody's in."],
	"m_c3c": ["Brann the Smith", "Dad wouldn't walk past that door. I went and stood in it. It's only a room."],
	"m_cellar": ["", "Somebody lived in this house, and hid things, and meant to come back for them. You put the board down gently."],
	"m_moon": ["Tolly the Diver", "You put your hand in? In the dark? ...Good. That's how you're meant to."],
	"m_trail": ["", "It was a treasure hunt. By the look of the string, it was for a child, and it was about fifty years ago. You're glad somebody finished it."]}

func mission_by(id: String) -> Dictionary:
	for m in MISSIONS:
		if m.id == id: return m
	return {}

func stat(k: String) -> int:
	return int(s.get("stat", {}).get(k, 0))

func stat_add(k: String, n: int = 1) -> void:
	if not s.has("stat"): s.stat = {}
	s.stat[k] = int(s.stat.get(k, 0)) + n

func mission_prog(m: Dictionary) -> Array:
	var goal: int = int(m.get("goal", 1))
	var cur := 0
	match String(m.kind):
		"stat": cur = stat(m.key)
		"flag": cur = 1 if flag_get(m.key) else 0; goal = 1
		"depth": cur = int(s.mine_best)
		"circles": cur = s.elems.count(true)
		"bits":
			var b: int = int(s.get("acre", {}).get(m.key, 0))
			while b > 0: cur += b & 1; b >>= 1
		"acre": cur = int(s.get("acre", {}).get(m.key, 0))
		"plots": cur = s.plots.size()
		"friends":
			for id in NPCS: if hearts(id) >= int(m.hearts): cur += 1
	return [mini(cur, goal), goal]

# ---- achievements ("trophies"): permanent, no gold attached (missions already pay gold); checked every
# second or so while playing and announced with a toast. Stored as s.ach = {id: day unlocked}.
const ACHIEVEMENTS := [
	{"id": "a_fish3", "n": "Deep Pockets", "d": "Pull 10 treasures out of the water.", "kind": "stat", "key": "fish_treasure", "goal": 10},
	{"id": "a_secrets", "n": "Turned Over", "d": "Dig up every secret in the valley.", "kind": "stat", "key": "secrets", "goal": 20},
	{"id": "a_bees", "n": "Forty Thousand Opinions", "d": "Fill five hives in the glade.", "kind": "stat", "key": "hives_built", "goal": 5},
	{"id": "a_wed", "n": "A Year of Mud", "d": "Marry Dani.", "kind": "stat", "key": "wedding", "goal": 1},
	{"id": "a_build", "n": "Steading", "d": "Commission five farm buildings.", "kind": "stat", "key": "built", "goal": 5},
	{"id": "a_bun1", "n": "Hall Helper", "d": "Complete 3 Curator bundles.", "kind": "stat", "key": "bundles", "goal": 3},
	{"id": "a_bun2", "n": "Hall of Plenty", "d": "Complete all 6 Curator bundles.", "kind": "stat", "key": "bundles", "goal": 6},
	{"id": "a_h1", "n": "Green Thumb", "d": "Harvest 100 crops.", "kind": "stat", "key": "harvest", "goal": 100},
	{"id": "a_h2", "n": "Breadbasket", "d": "Harvest 500 crops.", "kind": "stat", "key": "harvest", "goal": 500},
	{"id": "a_f1", "n": "Patient Angler", "d": "Catch 25 fish.", "kind": "stat", "key": "fish", "goal": 25},
	{"id": "a_f2", "n": "Master of the Pier", "d": "Catch 100 fish.", "kind": "stat", "key": "fish", "goal": 100},
	{"id": "a_c1", "n": "Home Cook", "d": "Cook 25 dishes.", "kind": "stat", "key": "cooked", "goal": 25},
	{"id": "a_e1", "n": "Egg Money", "d": "Collect 30 animal products.", "kind": "stat", "key": "eggs", "goal": 30},
	{"id": "a_a1", "n": "Artisan", "d": "Make 10 artisan goods.", "kind": "stat", "key": "artisan", "goal": 10},
	{"id": "a_g1", "n": "Good Neighbour", "d": "Give 20 gifts.", "kind": "stat", "key": "gifts", "goal": 20},
	{"id": "a_r1", "n": "Dependable", "d": "Finish 10 villager requests.", "kind": "stat", "key": "requests", "goal": 10},
	{"id": "a_m1", "n": "Curator's Friend", "d": "Donate 10 items to the museum.", "kind": "stat", "key": "donated", "goal": 10},
	{"id": "a_fe", "n": "Life of the Party", "d": "Join 4 festivals.", "kind": "stat", "key": "festivals", "goal": 4},
	{"id": "a_gu", "n": "Copper Hearted", "d": "Complete 5 guild contracts.", "kind": "stat", "key": "contracts", "goal": 5},
	{"id": "a_k1", "n": "Monster Hunter", "d": "Defeat 50 foes.", "kind": "stat", "key": "kills", "goal": 50},
	{"id": "a_k2", "n": "Slayer", "d": "Defeat 250 foes.", "kind": "stat", "key": "kills", "goal": 250},
	{"id": "a_d1", "n": "Down the Shaft", "d": "Reach floor 10 of the Old Mine.", "kind": "mine", "goal": 10},
	{"id": "a_d2", "n": "Deep Delver", "d": "Reach floor 25 of the Old Mine.", "kind": "mine", "goal": 25},
	{"id": "a_ci", "n": "Circle Keeper", "d": "Wake all four elemental circles.", "kind": "circles", "goal": 4},
	{"id": "a_bo", "n": "Guardian Breaker", "d": "Defeat 4 guardians.", "kind": "bosses", "goal": 4},
	{"id": "a_ri", "n": "Above the Snow", "d": "Set foot on Highland Ridge.", "kind": "flag", "key": "ridge_seen", "goal": 1},
	{"id": "a_hw", "n": "Be a Tree", "d": "Follow the white hart home.", "kind": "flag", "key": "hart_followed", "goal": 1},
	{"id": "a_fg", "n": "Nearly Everything", "d": "Fill Bree's field guide.", "kind": "flag", "key": "guide_full", "goal": 1},
	{"id": "a_ho", "n": "Under the Fen", "d": "Drain the court in Sunken Hollow.", "kind": "flag", "key": "hollow_dry", "goal": 1},
	{"id": "a_wk", "n": "Put Right", "d": "Finish all four valley works.", "kind": "flag", "key": "works_all", "goal": 1},
	{"id": "a_hk", "n": "All the Way Home", "d": "Hang a lamp on all twelve old hooks.", "kind": "stat", "key": "hooks", "goal": 12},
	{"id": "a_vw", "n": "Nothing Up My Sleeve", "d": "Earn ten marks from the vow stone.", "kind": "stat", "key": "vow_marks", "goal": 10},
	{"id": "a_cg1", "n": "Shuffle Up", "d": "Win a game of Summonforge.", "kind": "cardwins", "goal": 1},
	{"id": "a_cg2", "n": "Table Regular", "d": "Win 15 games of Summonforge.", "kind": "cardwins", "goal": 15},
	{"id": "a_cg3", "n": "A Proper Collection", "d": "Collect 100 Summonforge cards.", "kind": "cards", "goal": 100},
	{"id": "a_cg4", "n": "The Whole Book", "d": "Collect every Summonforge card.", "kind": "cards", "goal": 438},
	{"id": "a_ch", "n": "The Last Calling", "d": "Finish the story.", "kind": "flag", "key": "ending", "goal": 1},
	{"id": "a_ar", "n": "Arena Champion", "d": "Hold all ten waves of the Summonforge Arena.", "kind": "arena", "goal": 10},
	{"id": "a_he", "n": "Best Friends", "d": "Reach 10 hearts with any villager.", "kind": "hearts", "goal": 10},
	{"id": "a_go", "n": "Well Off", "d": "Hold 5,000 gold at once.", "kind": "gold", "goal": 5000},
	{"id": "a_yr", "n": "A Full Year", "d": "Live through a whole fifty-six day year.", "kind": "day", "goal": 57},
]

func ach_prog(a: Dictionary) -> Array:
	var goal: int = int(a.goal)
	var cur := 0
	match String(a.kind):
		"stat": cur = stat(a.key)
		"mine": cur = int(s.get("mine_best", 0))
		"circles": cur = s.elems.count(true)
		"bosses": cur = int(s.get("bosses", 0))
		"chapter": cur = int(s.get("chapter", 1))
		"flag": cur = 1 if flag_get(String(a.key)) else 0
		"arena": cur = int(s.get("arena_best", 0))
		"cardwins": cur = Cl.wins()
		"cards": cur = Cl.owned_n()
		"gold": cur = int(s.get("gold", 0))
		"day": cur = int(s.get("day", 1))
		"hearts":
			for id in NPCS: cur = maxi(cur, hearts(id))
	return [mini(cur, goal), goal]

func ach_have(id: String) -> bool:
	return s.get("ach", {}).has(id)

func ach_count() -> int:
	return s.get("ach", {}).size()

# unlocks anything newly earned and returns their names (empty most of the time)
func ach_check() -> Array:
	var got: Array = []
	for a in ACHIEVEMENTS:
		if ach_have(a.id): continue
		var p: Array = ach_prog(a)
		if int(p[0]) >= int(p[1]):
			if not s.has("ach"): s.ach = {}
			s.ach[a.id] = int(s.get("day", 1))
			got.append(a.n)
	return got

func mission_visible(m: Dictionary) -> bool:
	if m.has("after") and not flag_get(String(m.after)): return false
	if m.get("need", "") == "ch1" and not bool(s.get("ch1_done", false)): return false
	return true


# ---- the ledger: everything the save has been counting, plus one overall completion figure.
# Stardew puts a statistics page in its menu; this is the same idea, read straight off the counters.
const STAT_ROWS := [
	["Crops harvested", "harvest"], ["Fish caught", "fish"], ["Sea fish caught", "seafish"],
	["Treasures pulled from the water", "fish_treasure"], ["Dishes cooked", "cooked"],
	["Artisan goods made", "artisan"], ["Jars of honey", "honey"], ["Eggs collected", "eggs"],
	["Monsters slain", "kills"], ["Gifts given", "gifts"], ["Odd jobs finished", "odd_jobs"],
	["Guild contracts completed", "contracts"], ["Finds donated to the museum", "donated"],
	["Bundles completed", "bundles"], ["Festivals attended", "festivals"], ["Crows chased off", "crows"],
	["Wishes made at the well", "wishes"], ["Braziers lit", "braziers"],
	["Gathered in the wilds", "wild_picked"], ["Secrets turned over", "secrets"]]

func completion() -> Array:
	var have := 0
	var total := 0
	have += museum().size(); total += RELIC_ORDER.size()
	have += bundles_done(); total += BUNDLE_ORDER.size()
	have += ach_count(); total += ACHIEVEMENTS.size()
	for m in MISSIONS:
		total += 1
		if mission_done(m): have += 1
	for k in SKILLS:
		have += mini(skill(k), 10); total += 10
	have += mini(int(s.get("mine_best", 0)), 40); total += 40
	have += secrets_found(); total += secrets_total()
	have += int(s.bosses); total += 4
	have += s.runes.count(true); total += 6
	return [have, total]

func mission_done(m: Dictionary) -> bool:
	var p := mission_prog(m)
	return int(p[0]) >= int(p[1])

func mission_claimed(id: String) -> bool:
	return bool(s.get("mclaim", {}).get(id, false))

func mission_claim(id: String) -> String:
	for m in MISSIONS:
		if m.id != id: continue
		if mission_claimed(id): return "Already claimed."
		if not mission_done(m): return "Not finished yet."
		if not s.has("mclaim"): s.mclaim = {}
		s.mclaim[id] = true
		s.gold += int(m.gold)
		var txt := "%s complete! +%dg" % [m.n, int(m.gold)]
		if m.has("ore"): s.ore += int(m.ore); txt += ", +%d ore" % int(m.ore)
		if m.has("give"):
			for q in m.give: inv_add("seeds", String(q[0]), int(q[1]))
			txt += ", +" + String(m.gives)
		return txt
	return "Unknown mission."

func missions_ready() -> int:
	var n := 0
	for m in MISSIONS:
		if mission_visible(m) and mission_done(m) and not mission_claimed(m.id): n += 1
	return n

# ---------------------------------------------------------------- radiant odd jobs (random giver, task and reward, endless, like Skyrim's radiant quests)
const RAD_FETCH := ["turnip", "potato", "pumpkin", "glowcap", "ember", "egg", "milk", "perch", "carp", "trout", "dish_stew", "dish_tart", "jam_turnip"]
const RAD_MAX := 3
const RAD_LIFE := 6

func rad_gen(day: int, slot: int, serial: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = day * 7351 + slot * 131 + serial * 977 + 11
	var who: String = NPCS.keys()[r.randi() % NPCS.size()]
	var types: Array = ["fetch", "fetch", "cook", "fish"]
	if hostile_open(): types.append_array(["hunt", "hunt", "delve"])
	var t: String = types[r.randi() % types.size()]
	var tier := 1 + mini(int(s.get("rad_done", 0)) / 5, 4)
	var j := {"id": "r%d_%d_%d" % [day, slot, serial], "t": t, "who": who, "exp": day + RAD_LIFE, "base": 0, "tier": tier}
	match t:
		"fetch":
			var it: String = RAD_FETCH[r.randi() % RAD_FETCH.size()]
			var n: int = 2 + r.randi() % 4
			j.it = it; j.n = n; j.gold = int(item_sell(it) * n * 1.4) + 30 * tier
			j.text = "%s needs %d %s. Bring them to me." % [NPCS[who].n, n, item_name(it).to_lower()]
		"cook":
			var n2: int = 2 + r.randi() % 3
			j.n = n2; j.gold = 90 + n2 * 25 * tier
			j.text = "%s is hosting supper and wants %d dishes cooked fresh." % [NPCS[who].n, n2]
		"fish":
			var n3: int = 3 + r.randi() % 4
			j.n = n3; j.gold = 70 + n3 * 20 * tier
			j.text = "%s fancies a fish supper. Catch %d fish." % [NPCS[who].n, n3]
		"hunt":
			var n4: int = 8 + r.randi() % 13
			j.n = n4; j.gold = 110 + n4 * 9 * tier
			j.text = "%s is nervous about the dark. Defeat %d creatures in the mine or the Descent." % [NPCS[who].n, n4]
		"delve":
			var f: int = maxi(3, int(s.mine_best) + 2 + r.randi() % 3)
			j.n = f; j.gold = 150 + f * 14 * tier
			j.text = "%s wants proof the mine can be beaten. Reach floor %d." % [NPCS[who].n, f]
	j.pts = 6 + r.randi() % 5
	return j

func rad_state() -> Dictionary:
	if not s.has("rad"): s.rad = {"day": -1, "offers": [], "active": [], "serial": 0}
	return s.rad

func rad_refresh() -> void:
	var st := rad_state()
	if int(st.day) == int(s.day): return
	st.day = int(s.day)
	st.active = st.active.filter(func(j): return int(j.exp) >= int(s.day))
	st.offers = []
	for slot in 3:
		st.serial = int(st.serial) + 1
		st.offers.append(rad_gen(int(s.day), slot, int(st.serial)))

func rad_progress(j: Dictionary) -> Array:
	var cur := 0
	match String(j.t):
		"fetch": cur = crops_of(j.it)
		"cook": cur = stat("cooked") - int(j.base)
		"fish": cur = stat("fish") - int(j.base)
		"hunt": cur = stat("kills") - int(j.base)
		"delve": cur = int(s.mine_best)
	return [mini(cur, int(j.n)), int(j.n)]

func rad_done(j: Dictionary) -> bool:
	var p := rad_progress(j)
	return int(p[0]) >= int(p[1])

func rad_accept(i: int) -> String:
	var st := rad_state()
	if st.active.size() >= RAD_MAX: return "You are already juggling %d jobs." % RAD_MAX
	if i < 0 or i >= st.offers.size(): return "That offer is gone."
	var j: Dictionary = st.offers[i]
	st.offers.remove_at(i)
	j.base = stat({"cook": "cooked", "fish": "fish", "hunt": "kills"}.get(j.t, "none"))
	st.active.append(j)
	return "Job taken: %s" % j.text

func rad_for(who: String) -> Dictionary:
	for j in rad_state().active:
		if j.who == who: return j
	return {}

func rad_turn_in(who: String) -> String:
	var st := rad_state()
	for k in st.active.size():
		var j: Dictionary = st.active[k]
		if j.who != who: continue
		if not rad_done(j): return "Not finished yet."
		if j.t == "fetch": take_any(j.it, int(j.n))
		s.gold += int(j.gold); add_friend(who, int(j.pts))
		s.rad_done = int(s.get("rad_done", 0)) + 1
		stat_add("odd_jobs")
		st.active.remove_at(k)
		return "Job done! +%dg and %d friendship with %s." % [int(j.gold), int(j.pts), NPCS[who].n]
	return "They have no job for you."

# ---------------------------------------------------------------- Chapter 3: Below the Cinder Stair
func braz_lit(i: int) -> bool:
	return flag_get("braz_%d" % i)

func braz_count() -> int:
	var n := 0
	for i in 4:
		if braz_lit(i): n += 1
	return n

func braz_light(i: int) -> String:
	if braz_lit(i): return "The %s flame already burns." % EL_NAME[i]
	if not bool(s.elems[i]): return "The brazier stays cold. Wake the %s circle in the Lost Temple first." % EL_NAME[i]
	s.flags["braz_%d" % i] = true
	stat_add("braziers")
	if braz_count() == 4: return "The fourth flame catches. Far below, something old unlatches. Search the road above the Descent gate."
	return "The %s flame catches and holds. (%d of 4 lit)" % [EL_NAME[i], braz_count()]

func ruins_open() -> String:
	if flag_get("c3_done"): return "The Forge Ruins are quiet now. The vault stands open."
	if braz_count() < 4: return "A sealed stone door, warm to the touch. Four cold braziers watch it. (%d of 4 lit)" % braz_count()
	s.flags["c3_done"] = true
	s.gold += 1500; s.bonus_en = int(s.get("bonus_en", 0)) + 10
	inv_add("seeds", "glowcap", 6)
	return "The door swings. Inside the Forge Ruins: Vazgul's anvil, cold, and a note in Ashe's hand: 'If you read this, the lamps held.' You take the vault's silver. +1500g, +10 energy for good, and a pouch of glowcap seed."

# ---------------------------------------------------------------- seasonal festivals: day 4 of every season, a stall on the village plaza
const FEST := {"plant": {"n": "Planting Festival", "season": 0}, "derby": {"n": "Fishing Derby", "season": 1}, "harvest": {"n": "Harvest Fair", "season": 2}, "lantern": {"n": "Lantern Night", "season": 3}}

const FEST_DAY := 11
func fest_key() -> String:
	if day_of_season() != FEST_DAY: return ""
	return ["plant", "derby", "harvest", "lantern"][season()]

# Vesper the travelling merchant sets up beside the fair stall: pays 50% extra for sea treasures, sells mystery sacks
const VESPER_BUYS := ["pearl", "lanternfin", "lobster", "tuna", "squid", "goldfin", "honey", "truffle"]
const SACK_COST := 250
const SACK_LOOT := ["pearl", "bright_feather", "trinket", "honey", "truffle", "banana", "cream", "ostrich_egg"]

func vesper_sell_all() -> String:
	var total := 0
	for k in VESPER_BUYS:
		var n: int = crops_of(k)
		if n <= 0: continue
		var gain: int = int(round(float(item_sell(k)) * 1.5)) * n
		inv_take("crops", k, n); total += gain
	if total <= 0: return "Vesper peers at your pack. 'Nothing I fancy today.'"
	s.gold += total; stat_add("vesper_sales")
	return "Vesper counts out %dg, a handsome price." % total

func fair_prize(hits: int) -> int:
	return [0, 0, 15, 40, 90, 250][clampi(hits, 0, 5)]

func vesper_sack(rng: RandomNumberGenerator) -> String:
	if int(s.gold) < SACK_COST: return "A sack costs %dg." % SACK_COST
	s.gold -= SACK_COST
	var k: String = SACK_LOOT[rng.randi() % SACK_LOOT.size()]
	inv_add("crops", k)
	return "Inside the sack: %s!" % item_name(k)

func fest_done() -> bool:
	return bool(s.get("fest_done", {}).get(str(int(s.day)), false))

func fest_mark() -> void:
	if not s.has("fest_done"): s.fest_done = {}
	s.fest_done[str(int(s.day))] = true
	stat_add("festivals")

func fish_note(id: String) -> void:
	if fest_key() != "derby": return
	var v: int = item_sell(id)
	var d: Dictionary = s.get("derby", {})
	if int(d.get("day", -1)) != int(s.day) or v > int(d.get("best", 0)):
		s.derby = {"day": int(s.day), "best": v, "fish": id}

func fest_enter() -> String:
	var k := fest_key()
	if k == "": return "No festival today."
	if fest_done(): return "You have already joined in today. Come back next season!"
	match k:
		"plant":
			var give := {"turnip": 3, "potato": 3, "pumpkin": 2}
			for c in give: inv_add("seeds", c, int(give[c]))
			for id in NPCS: add_friend(id, 5)
			fest_mark()
			return "Seed swap! You come home with 3 turnip, 3 potato and 2 pumpkin seeds, and everyone is a little friendlier. (+5 friendship with all)"
		"derby":
			var d: Dictionary = s.get("derby", {})
			if int(d.get("day", -1)) != int(s.day): return "Bring me a fish caught today at the pond. The biggest catch wins."
			var b: int = int(d.best)
			var prize: int = 400 if b >= 150 else (200 if b >= 80 else 80)
			s.gold += prize; fest_mark()
			return "Your %s (worth %dg) takes %s place! Prize: %dg." % [item_name(String(d.fish)), b, "first" if prize == 400 else ("second" if prize == 200 else "third"), prize]
		"harvest":
			var best := 0; var bid := ""
			for it in s.crops:
				var base: String = String(it).trim_suffix("_s").trim_suffix("_g")
				if CROPS.has(base) and int(s.crops[it]) > 0 and item_sell(it) > best: best = item_sell(it); bid = it
			if bid == "": return "Bring your best crop to show the judges."
			var prize2: int = 500 if best >= 200 else (250 if best >= 100 else 100)
			s.gold += prize2; fest_mark()
			return "The judges love your %s (worth %dg). Prize: %dg and a blue ribbon!" % [item_name(bid), best, prize2]
		"lantern":
			if float(s.time) < 18.0: return "Lantern Night starts at 6pm. Come back after dark."
			for id2 in NPCS: add_friend(id2, 8)
			s.en = float(max_en()); fest_mark()
			return "You hang a lantern and the whole village glows. Your strength returns. (+8 friendship with all)"
	return ""


# ---------------------------------------------------------------- The wider valley
# Two places to walk out to, each with its own gathering and its own buried secrets. Nodes reset
# daily like the glade's herbs; the secrets are found once and stay found.
const WILDS := {
	"fen": {"n": "The Hollow Fen", "nodes": 6, "items": ["reedmace", "bogbean", "marshcap", "fenglass"]},
	"orchard": {"n": "The Old Orchard", "nodes": 6, "items": ["crabapple", "quince", "orchardmint", "bramblehoney"]},
	"pasture": {"n": "Thistledown Pasture", "nodes": 5, "items": ["dandelion", "sweetpea", "hazelnut", "winterroot", "berry"]},
	"cove": {"n": "Tidal Cove", "nodes": 8, "items": ["cockle", "periwinkle", "scallop", "topshell", "razorshell", "cowrie", "sanddollar", "wentletrap", "driftwood", "coconut"]},
	"ridge": {"n": "Highland Ridge", "nodes": 8, "items": ["snowbell", "cloudberry", "frostmoss", "skyfeather"]},
	"hollow": {"n": "Sunken Hollow", "nodes": 8, "items": ["moonlily", "lanterncap", "watercress", "votive"]},
	"waste": {"n": "The Amber Waste", "nodes": 8, "items": ["date", "aloe", "pricklypear", "sandrose"]},
	"hart": {"n": "The Hartwood", "nodes": 8, "items": ["mushroom", "berry", "hazelnut", "leek", "spiceberry", "holly", "dandelion"]},
	"thorn": {"n": "Thornwood", "nodes": 6, "items": ["leek", "spiceberry", "mushroom", "hazelnut", "holly", "berry"]}}

const SECRETS := {
	"hart": [
		{"id": "ht_whistle", "n": "a drover's whistle", "item": "old_relic", "text": "A tin whistle, trodden flat in the middle. Four hundred sheep went past here twice a year. You blow it anyway, and something a long way off says *baa*."},
		{"id": "ht_shoe", "n": "a small brass bell", "item": "amber_shard", "text": "A bell for a very small animal, with the clapper taken out on purpose. Somebody had a tame hare and didn't want the fox to know."},
		{"id": "ht_mason", "n": "the mason's lunch", "item": "clay_idol", "text": "A crust like a brick, a cheese you don't look at twice, and a little clay deer with its ears still sharp. He'd been practising."}],
	"waste": [
		{"id": "aw_cup", "n": "a tea glass", "item": "glass_orb", "text": "A little tea glass, not a chip on it, wrapped in a sock and buried on purpose. Somebody was going to be back for it by teatime."},
		{"id": "aw_bell", "n": "a camel bell", "item": "ancient_coin", "text": "A brass bell, and the coin's been folded over to make the clapper. It still works. Something a long way off answers it, and you stop ringing."},
		{"id": "aw_map", "n": "a map on a tile", "item": "clay_idol", "text": "A map scratched on a tile: a dome, a pool, a lion, and an arrow off the edge that says LANTERNREST, NICE PEOPLE, BRING SALT."}],
	"ridge": [
		{"id": "hr_boot", "n": "the climber's boot", "item": "fossil_antler", "text": "One boot, laced, with a bit of antler tucked down inside it for luck. There's no other boot. You decide he hopped."},
		{"id": "hr_tin", "n": "the summit tin", "item": "ancient_coin", "text": "A biscuit tin of names on scraps of paper, every one with a date. The oldest says only 'windy'. The coin was holding them down."},
		{"id": "hr_wick", "n": "the beacon keeper's box", "item": "amber_shard", "text": "Spare wicks, a tinderbox and a rota. The last name on the rota has been crossed out and written in again four times. Nobody came to relieve them."}],
	"hollow": [
		{"id": "sh_key", "n": "the verger's key", "item": "old_relic", "text": "A key as long as your hand, for a door that isn't there any more. Somebody locked up on the last night. Somebody thought they'd be back."},
		{"id": "sh_dolls", "n": "the row of dolls", "item": "clay_idol", "text": "Five little clay people, set in a line facing the water. The smallest is wearing a scrap of real cloth."},
		{"id": "sh_bell", "n": "the hand bell", "item": "glass_orb", "text": "A hand bell with the clapper wrapped in wool, so it wouldn't ring. You leave the wool on."}],
	"cove": [
		{"id": "cv_bottle", "n": "a corked bottle", "item": "glass_orb", "text": "The paper inside has gone to mush but for three words: 'lamp still lit'. The bottle's stopper is a glass orb."},
		{"id": "cv_anchor", "n": "a hand anchor", "item": "old_relic", "text": "A little iron anchor, small enough to carry. T.B. is stamped on the shank, the same letters as on the boathouse latch."},
		{"id": "cv_toy", "n": "a carved gull", "item": "clay_idol", "text": "A gull carved out of driftwood, one wing worn flat from being held. Somebody small lost it, and somebody big came back to look."}],
	"thorn": [
		{"id": "th_axe", "n": "the woodcutter's cache", "item": "clay_idol", "text": "An axe head, a whetstone and a clay figure, wrapped in oilcloth and buried under a stump. He meant to come back for it."},
		{"id": "th_name", "n": "the carved name", "item": "fossil_antler", "text": "Aldric's name is cut into a root, low down, at a child's height. An antler is laid under it like a bookmark."},
		{"id": "th_lantern", "n": "the lost lantern", "item": "glass_orb", "text": "A lantern with a glass orb where the candle should be. Whoever carried it found their way home without it, or didn't."}],
	"fen": [
		{"id": "fen_boat", "n": "the sunken boat", "item": "old_relic", "text": "A hull sticks out of the peat, keel up. Odo's name is burnt into the transom, and a much older name under it."},
		{"id": "fen_stone", "n": "the leaning stone", "item": "ancient_coin", "text": "A standing stone, half swallowed. Coins have been pressed into the moss by people who wanted something."},
		{"id": "fen_lamp", "n": "the drowned lamp", "item": "glass_orb", "text": "A lamp on a pole, still upright in four feet of water, still faintly warm. Ashe will want to hear about this one."}],
	"orchard": [
		{"id": "orc_cellar", "n": "the orchard cellar", "item": "clay_idol", "text": "Steps down to a door nobody has opened in forty years. Inside: shelves, jars, and something small and clay-coloured watching the stairs."},
		{"id": "orc_hive", "n": "the wall hive", "item": "amber_shard", "text": "Bees have been living in the orchard wall since before you were born. The comb has gone hard as resin."},
		{"id": "orc_grave", "n": "Aldric's bench", "item": "fossil_antler", "text": "A bench facing the best tree, worn in one spot. Under it, wrapped in oilcloth, something he meant to keep."}],
	"pasture": [
		{"id": "pas_bell", "n": "the cow bell", "item": "ancient_coin", "text": "A bell on a rotted strap, packed with earth. Somebody's best milker, years ago, and a coin wedged in the clapper for luck."},
		{"id": "pas_wheel", "n": "the mill wheel's pin", "item": "old_relic", "text": "The iron pin from the old mill wheel, sunk in the bank where it fell. The mill's mark is cast into it, and a date older than the village."}]}

# ---- the valley's own secrets: twelve places across the overworld where something is buried.
# Your companion picks one a day and will not shut up about it until you dig.
const OSECRETS := [
	{"id": "os_cairn", "n": "the fallen cairn", "where": "the top field, where the stones lean",
		"text": "The cairn on the top field has been pulled apart and put back wrong. Under the bottom stone, a purse nobody came back for.",
		"give": {"gold": 420}},
	{"id": "os_scarecrow", "n": "the old scarecrow post", "where": "the farm's north hedge",
		"text": "A post with no scarecrow on it, and a tin box wired to the back of it. Seeds, kept dry, kept for someone.",
		"give": {"seeds": "ember", "n": 5}},
	{"id": "os_pine", "n": "the hollow pine", "where": "the trees just inside the Lost Temple's gate",
		"text": "One pine in the forest rings hollow. There is a hole at knee height, and an arm's length in, a wrapped bundle.",
		"give": {"item": "old_relic"}},
	{"id": "os_spring", "n": "the cold spring", "where": "the forest, by the water",
		"text": "Water coming straight up out of the ground, clear and painfully cold. People have been dropping coins in it for a very long time.",
		"give": {"item": "ancient_coin"}},
	{"id": "os_boundary", "n": "the boundary stone", "where": "the Lost Temple, down in its south-west corner",
		"text": "A boundary stone with two farms' marks on it, one scratched out. Behind it, a slate with a tally and a name.",
		"give": {"gold": 300, "item": "clay_idol"}},
	{"id": "os_kiln", "n": "the collapsed kiln", "where": "the cinder flats",
		"text": "A charcoal kiln, fallen in on itself. The fire went out mid-burn and whatever they were firing is still in there.",
		"give": {"item": "glass_orb"}},
	{"id": "os_ash", "n": "the ash pit", "where": "the cinder flats, downwind",
		"text": "Ash a foot deep, and under it a layer that is not ash at all. Somebody smelted here, badly, and left in a hurry.",
		"give": {"ore": 6, "gold": 160}},
	{"id": "os_well", "n": "the dry well", "where": "behind the village",
		"text": "A well that ran dry before Marta was born. Halfway down, a ledge, and on the ledge a bundle in oilcloth.",
		"give": {"item": "amber_shard"}},
	{"id": "os_shrine", "n": "the roadside shrine", "where": "the village square's quiet corner",
		"text": "A shrine the size of a shoebox, built into a wall. Offerings behind the little door: dried flowers, a ring, forty years of small coins.",
		"give": {"gold": 540}},
	{"id": "os_nets", "n": "the net store", "where": "the harbour, under the walkway",
		"text": "A hatch under the harbour boards, full of nets gone to lace. Wedged at the back, a crate stamped with a mark nobody uses now.",
		"give": {"item": "fossil_antler"}},
	{"id": "os_tide", "n": "the tide line", "where": "the harbour, where the sea gives things back",
		"text": "Low tide, and the sea has handed back something it took. Glass, worn soft, and under the glass something that is not glass.",
		"give": {"item": "geode", "n": 3, "gold": 120}},
	{"id": "os_gate", "n": "the gate's foundation", "where": "at the descent gate itself",
		"text": "A loose flag at the foot of the gate. Beneath it a hollow, lined with lead, and a thing somebody meant the gate never to have.",
		"give": {"item": "ember_crystal"}}]

func osecret_found(id: String) -> bool:
	return flag_get("sec_" + id)

func osecrets_found() -> int:
	var n := 0
	for o in OSECRETS:
		if osecret_found(String(o.id)): n += 1
	return n

# which valley secret your companion is following today, or -1 if none are left
func opet_scent() -> int:
	if pet_active() < 0: return -1
	var left: Array = []
	for i in OSECRETS.size():
		if not osecret_found(String(OSECRETS[i].id)): left.append(i)
	if left.is_empty(): return -1
	return int(left[(int(s.day) * 5 + 3) % left.size()])

func osecret_dig(i: int) -> Dictionary:
	if i < 0 or i >= OSECRETS.size(): return {"ok": false, "text": "Nothing here."}
	var o: Dictionary = OSECRETS[i]
	if osecret_found(String(o.id)): return {"ok": false, "text": "You have already turned this over."}
	if not spend(6.0): return {"ok": false, "text": "Too tired to dig."}
	set_flag("sec_" + String(o.id))
	stat_add("secrets")
	xp_add("forage", 20)
	var g2: Dictionary = o.give
	var won: Array = []
	if g2.has("gold"):
		s.gold += int(g2.gold); won.append("%dg" % int(g2.gold))
	if g2.has("ore"):
		s.ore += int(g2.ore); won.append("%d ore" % int(g2.ore))
	if g2.has("seeds"):
		var sn: int = int(g2.get("n", 1))
		inv_add("seeds", String(g2.seeds), sn); won.append("%d %s seeds" % [sn, String(g2.seeds)])
	if g2.has("item"):
		var n2: int = int(g2.get("n", 1))
		inv_add("crops", String(g2.item), n2)
		won.append("%d %s" % [n2, item_name(String(g2.item))] if n2 > 1 else item_name(String(g2.item)))
	return {"ok": true, "text": String(o.text), "n": String(o.n), "won": ", ".join(won)}

func wild_open(k: String) -> bool:
	return k == "orchard" or flag_get("ch1")  or bool(s.get("ch1_done", false))

func wnode_ready(k: String, i: int) -> bool:
	return int(s.get("wnode", {}).get("%s%d" % [k, i], -1)) != int(s.day)

func wnode_item(k: String, i: int) -> String:
	var pool: Array = []
	for it in WILDS[k].items:
		if (FORAGE[it].se as Array).has(season()): pool.append(it)
	if pool.is_empty(): pool = [String(WILDS[k].items[0])]
	return String(pool[(int(s.day) * 3 + i * 7) % pool.size()])

func wnode_pick(k: String, i: int) -> String:
	if not wnode_ready(k, i): return "Nothing left here today."
	if not spend(2.0): return "Too tired to forage."
	var it: String = wnode_item(k, i)
	var n: int = 1 + (1 if randf() < 0.18 + pstat("dbl") else 0)
	inv_add("crops", it, n)
	shell_mark(it)
	if not s.has("wnode"): s["wnode"] = {}
	s["wnode"]["%s%d" % [k, i]] = int(s.day)
	xp_add("forage", 5)
	stat_add("wild_picked", n)
	return "Gathered %d %s.%s" % [n, item_name(it).to_lower(), pale_roll(it, randf())]

func secret_found(id: String) -> bool:
	return flag_get("sec_" + id)

func secrets_found() -> int:
	var n := 0
	for k in SECRETS:
		for sx in SECRETS[k]:
			if secret_found(String(sx.id)): n += 1
	return n + osecrets_found()

func secrets_total() -> int:
	var n: int = OSECRETS.size()
	for k in SECRETS: n += (SECRETS[k] as Array).size()
	return n

# which secret your companion is interested in today, if any are left here
func pet_scent(k: String) -> int:
	if pet_active() < 0 or not SECRETS.has(k): return -1
	var left: Array = []
	for i in (SECRETS[k] as Array).size():
		if not secret_found(String(SECRETS[k][i].id)): left.append(i)
	if left.is_empty(): return -1
	return int(left[int(s.day) % left.size()])

func secret_dig(k: String, i: int) -> Dictionary:
	var sx: Dictionary = SECRETS[k][i]
	if secret_found(String(sx.id)): return {"ok": false, "text": "You have already turned this over."}
	if not spend(6.0): return {"ok": false, "text": "Too tired to dig."}
	set_flag("sec_" + String(sx.id))
	inv_add("crops", String(sx.item))
	stat_add("secrets")
	xp_add("forage", 15)
	return {"ok": true, "text": String(sx.text), "item": String(sx.item), "n": String(sx.n)}

# ---------------------------------------------------------------- Greenwood Glade: hives, herbs and a hidden spring
const HIVE_COST := 150
const HIVE_FRAME_COST := 220     # a framed hive: easier to work, one more jar
const GLADE_HERBS := 3
const HIVES := 5
const BANK_COST := 180           # the wildflower bank the whole glade forages from

# Honey takes the flavour of whatever is in bloom, so each season fills a different jar. This is
# what gives a hive somewhere to go: the glade pays differently across the year, and the bank
# and a framed hive stack on top of it.
const HONEYS := {
	"honey_clover": {"n": "Clover honey", "sell": 55, "se": 0},
	"honey_meadow": {"n": "Meadow honey", "sell": 70, "se": 1},
	"honey_heather": {"n": "Heather honey", "sell": 95, "se": 2},
	"honey_frost": {"n": "Frost honey", "sell": 130, "se": 3}}

func honey_of(se: int = -1) -> String:
	var q: int = season() if se < 0 else se
	for k in HONEYS:
		if int(HONEYS[k].se) == q: return k
	return "honey_clover"

func hive_built(i: int) -> bool:
	return bool(s.get("hives", {}).get(str(i), false))

func hive_framed(i: int) -> bool:
	return bool(s.get("hive_fr", {}).get(str(i), false))

func hive_ready(i: int) -> bool:
	return hive_built(i) and int(s.get("hive_day", {}).get(str(i), -1)) != int(s.day)

func bank_built() -> bool:
	return flag_get("bee_bank")

func bank_tended() -> bool:
	return int(s.get("bank_day", -1)) == int(s.day)

func bank_build() -> String:
	if bank_built(): return "The wildflower bank is already sown."
	if int(s.gold) < BANK_COST: return "Sowing the bank costs %dg." % BANK_COST
	s.gold -= BANK_COST; set_flag("bee_bank")
	return "You sow the bank with clover and vetch. Tend it each morning and the hives will notice."

func bank_tend() -> String:
	if not bank_built(): return "There is nothing sown here yet."
	if bank_tended(): return "You have already weeded the bank today."
	if not spend(4.0): return "Too tired to work the bank."
	s["bank_day"] = int(s.day)
	xp_add("forage", 4)
	return "You weed and water the bank. The bees are busy on it already."

func hive_build(i: int) -> String:
	if hive_built(i): return "Already installed."
	if int(s.gold) < HIVE_COST: return "A hive costs %dg." % HIVE_COST
	s.gold -= HIVE_COST
	if not s.has("hives"): s.hives = {}
	s.hives[str(i)] = true
	stat_add("hives_built")
	if not s.has("hive_day"): s.hive_day = {}
	s.hive_day[str(i)] = int(s.day)
	return "Hive installed. Bees will have honey from tomorrow."

func hive_frame(i: int) -> String:
	if not hive_built(i): return "There is no hive here yet."
	if hive_framed(i): return "This one is already framed."
	if int(s.gold) < HIVE_FRAME_COST: return "Framing a hive costs %dg." % HIVE_FRAME_COST
	s.gold -= HIVE_FRAME_COST
	if not s.has("hive_fr"): s.hive_fr = {}
	s.hive_fr[str(i)] = true
	return "Framed. You will get a jar more out of this one."

# what a single hive would give right now, and why
func hive_yield(i: int) -> int:
	var n: int = 1 if season() == 3 else 2
	if hive_framed(i): n += 1
	if bank_tended(): n += 1
	if hearts("wren") >= 6: n += 1
	return n

# the chance of a speciality jar: nothing from a bare hive, better once it is framed and the
# bank is in flower, and better again on a lucky day
func hive_special_odds(i: int) -> float:
	var c := 0.0
	if hive_framed(i): c += 0.25
	if bank_tended(): c += 0.25
	if hearts("wren") >= 6: c += 0.10
	# luck tilts a chance you have already earned; it never conjures one out of a bare hive
	if c <= 0.0: return 0.0
	return clampf(c + 0.08 * luck(), 0.02, 0.75)

func hive_collect(i: int) -> String:
	if not hive_ready(i): return "The bees are still working."
	var n: int = hive_yield(i)
	inv_add("crops", "honey", n)
	stat_add("honey", n)
	s.hive_day[str(i)] = int(s.day)
	xp_add("farm", 3)
	var out := "Collected %d honey." % n
	var r := RandomNumberGenerator.new(); r.seed = int(s.day) * 331 + i * 17
	if r.randf() < hive_special_odds(i):
		var hk: String = honey_of()
		inv_add("crops", hk)
		stat_add("honey_special")
		out += " One comb came out pure: a jar of %s." % String(HONEYS[hk].n).to_lower()
	return out

func glade_herb_ready(i: int) -> bool:
	return int(s.get("glade_herb", {}).get(str(i), -1)) != int(s.day)

func glade_herb_item(i: int) -> String:
	var opts: Array = []
	for k in FORAGE:
		if (FORAGE[k].se as Array).has(season()) and not bool(FORAGE[k].get("beach", false)): opts.append(k)
	opts.sort()
	return opts[(int(s.day) + i) % opts.size()] if not opts.is_empty() else "berry"

func glade_herb_pick(i: int) -> String:
	if not glade_herb_ready(i): return "Picked clean today."
	var it: String = glade_herb_item(i)
	inv_add("crops", it)
	if not s.has("glade_herb"): s.glade_herb = {}
	s.glade_herb[str(i)] = int(s.day)
	return "Gathered %s." % item_name(it)

func glade_spring() -> String:
	if int(s.get("spring_day", -1)) == int(s.day): return "The spring is still. You drank already today."
	s.spring_day = int(s.day)
	s.en = float(max_en())
	s.spring_n = int(s.get("spring_n", 0)) + 1
	var msg := "Cold, sweet water. Your strength returns."
	if int(s.spring_n) == 7:
		s.bonus_en = int(s.get("bonus_en", 0)) + 5
		msg += " Seven drinks in: the glade blesses you with +5 energy for good."
	return msg

# ---------------------------------------------------------------- Adventurers' Guild: repeatable contracts and a rank ladder
const GUILD_RANKS := [["Recruit", 0], ["Copper", 3], ["Iron", 8], ["Silver", 15], ["Gold", 25], ["Mythic", 40]]
const GUILD_MAX := 2

func guild_done() -> int:
	return int(s.get("guild_done", 0))

func guild_rank() -> int:
	var r := 0
	for i in GUILD_RANKS.size():
		if guild_done() >= int(GUILD_RANKS[i][1]): r = i
	return r

func guild_state() -> Dictionary:
	if not s.has("guild"): s.guild = {"day": -1, "offers": [], "active": [], "serial": 0}
	return s.guild

func guild_gen(day: int, slot: int, serial: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = day * 4057 + slot * 211 + serial * 733 + 5
	var rk: int = guild_rank()
	var mult: float = 1.0 + 0.12 * float(rk)
	var types: Array = ["ore", "bars"]
	if hostile_open(): types.append_array(["slay", "slay", "delve"])
	var t: String = types[r.randi() % types.size()]
	var j := {"id": "g%d_%d_%d" % [day, slot, serial], "t": t, "base": 0}
	match t:
		"slay":
			var n: int = 10 + r.randi() % 21
			j.n = n; j.gold = int((100 + n * 12) * mult)
			j.text = "Cull: defeat %d creatures" % n
		"ore":
			var n2: int = 5 + r.randi() % 11
			j.n = n2; j.gold = int((60 + n2 * 14) * mult)
			j.text = "Supply: deliver %d ore" % n2
		"bars":
			var n3: int = 2 + r.randi() % 4
			j.n = n3; j.gold = int((90 + n3 * 50) * mult)
			j.text = "Supply: deliver %d metal bars" % n3
		"delve":
			var f: int = maxi(3, int(s.get("mine_best", 0)) + 1 + r.randi() % 3)
			j.n = f; j.gold = int((140 + f * 16) * mult)
			j.text = "Expedition: reach mine floor %d" % f
	return j

func guild_refresh() -> void:
	var st := guild_state()
	if int(st.day) == int(s.day): return
	st.day = int(s.day)
	st.offers = []
	for slot in 3:
		st.serial = int(st.serial) + 1
		st.offers.append(guild_gen(int(s.day), slot, int(st.serial)))

func guild_progress(j: Dictionary) -> Array:
	var cur := 0
	match String(j.t):
		"slay": cur = stat("kills") - int(j.base)
		"ore": cur = int(s.ore)
		"bars": cur = int(s.get("bars", 0))
		"delve": cur = int(s.get("mine_best", 0))
	return [mini(cur, int(j.n)), int(j.n)]

func guild_ready(j: Dictionary) -> bool:
	var p := guild_progress(j)
	return int(p[0]) >= int(p[1])

func guild_accept(i: int) -> String:
	var st := guild_state()
	if st.active.size() >= GUILD_MAX: return "The guild lets you hold %d contracts at once." % GUILD_MAX
	if i < 0 or i >= st.offers.size(): return "That contract is gone."
	var j: Dictionary = st.offers[i]
	st.offers.remove_at(i)
	j.base = stat("kills") if j.t == "slay" else 0
	st.active.append(j)
	return "Contract taken: %s" % j.text

func guild_turn_in(k: int) -> String:
	var st := guild_state()
	if k < 0 or k >= st.active.size(): return "No such contract."
	var j: Dictionary = st.active[k]
	if not guild_ready(j): return "Not finished yet."
	if j.t == "ore": s.ore -= int(j.n)
	elif j.t == "bars": s.bars -= int(j.n)
	var rk0: int = guild_rank()
	s.gold += int(j.gold)
	s.guild_done = guild_done() + 1
	stat_add("contracts")
	st.active.remove_at(k)
	var msg := "Contract complete! +%dg." % int(j.gold)
	var rk1: int = guild_rank()
	if rk1 > rk0:
		s.gold += 100 * rk1
		msg += " Promoted to %s rank! +%dg." % [GUILD_RANKS[rk1][0], 100 * rk1]
	return msg

# ---------------------------------------------------------------- Chapter 2: The Quiet Hearth
const C2_DISH := {"marta": "pie", "wick": "soup", "tolly": "fishstew", "brann": "roast", "ashe": "tart"}

func c2_open() -> bool:
	return bool(s.get("ch1_done", false))

func c2_all() -> bool:
	for id in C2_DISH:
		if not flag_get("c2_" + id): return false
	return true

# ---------------------------------------------------------------- mine cart line: four stops you build and ride between
const CART_STOPS := {
	"farm": {"n": "Hearthfield farm", "pos": Vector2(470, 925)},
	"village": {"n": "Lanternrest plaza", "pos": Vector2(940, 2560)},
	"pass": {"n": "Mountain pass", "pos": Vector2(1424, 392)},
	"temple": {"n": "the temple road", "pos": Vector2(4290, 910)},
	"landing": {"n": "Delvers' Landing", "pos": Vector2(7130, 3724)},
	"quay": {"n": "Lantern Quay", "pos": Vector2(4700, 4170)}}
const CART_COST_STONE := 30
const CART_COST_GOLD := 120

func cart_built(k: String) -> bool:
	return bool(s.get("cart_st", {}).get(k, false))

func cart_build(k: String) -> String:
	if cart_built(k): return "Already built."
	if stone() < build_stone(CART_COST_STONE) or int(s.gold) < CART_COST_GOLD: return "A cart stop needs %d stone and %dg." % [build_stone(CART_COST_STONE), CART_COST_GOLD]
	stone_take(build_stone(CART_COST_STONE)); s.gold -= CART_COST_GOLD
	if not s.has("cart_st"): s.cart_st = {}
	s.cart_st[k] = true
	stat_add("cart_stops")
	return "%s cart stop built." % CART_STOPS[k].n

func cart_dests(from: String) -> Array:
	var out: Array = []
	for k in CART_STOPS:
		if k != from and cart_built(k): out.append(k)
	return out

func crop_total() -> int:
	var t := 0
	for k in s.crops: t += int(s.crops[k])
	return t

func item_sell(id: String) -> int:
	var b := _sell_base(id)
	if b <= 0: return b
	var m := 0.0
	if FORAGE.has(id): m = pstat("sell_forage") + (0.10 if flag_get("herb_sell") else 0.0)
	elif FISH.has(id): m = pstat("sell_fish")
	elif CROPS.has(id): m = pstat("sell_crop")
	elif id.begins_with("jam_") or id.begins_with("juice_") or id.begins_with("flour_") or id.begins_with("cloth_") or id.begins_with("cheese_"): m = pstat("sell_art")
	return int(round(float(b) * (1.0 + m)))

func _sell_base(id: String) -> int:
	if id.begins_with("dish_") and DISHES.has(id.substr(5)): return int(DISHES[id.substr(5)].sell)
	if FORAGE.has(id): return int(FORAGE[id].sell)
	if id.begins_with("jam_") and CROPS.has(id.substr(4)): return int(CROPS[id.substr(4)].sell) * 2 + 30
	if id.begins_with("juice_") and CROPS.has(id.substr(6)): return int(CROPS[id.substr(6)].sell) * 3
	if id.begins_with("flour_") and CROPS.has(id.substr(6)): return int(CROPS[id.substr(6)].sell) * 2 + 10
	if id.begins_with("cloth_") and PRODUCTS.has(id.substr(6)): return int(PRODUCTS[id.substr(6)].sell) * 3
	if id.begins_with("cheese_") and PRODUCTS.has(id.substr(7)): return int(PRODUCTS[id.substr(7)].sell) * 2 + 30
	if CROPS.has(id): return int(CROPS[id].sell)
	if PRODUCTS.has(id): return int(PRODUCTS[id].sell)
	if FISH.has(id): return int(FISH[id].sell)
	if id.begins_with("aged_roe_") and FISH.has(id.substr(9)): return roe_value(id.substr(9)) * 2
	if id.begins_with("roe_") and FISH.has(id.substr(4)): return roe_value(id.substr(4))
	return 0

# v3.9: Marta can only shift so many fish in a day. Fishing cost nothing and never ran out, so a day at the pond paid four times
# what a day of everything else does. Now a cast costs energy (`CAST_EN`) and the bin's price drops as the day's fish go in, the dearest first.
const CAST_EN := 4.0
const FISH_CURVE := [[6, 1.0], [6, 0.5], [1000000, 0.2]]
func fish_sold_today() -> int: return int(s.get("fish_sold", 0)) if int(s.get("fish_sday", -1)) == int(s.day) else 0
func fish_split() -> Dictionary:      # what each kind in your bag would fetch now, before the bin's own mark-up
	var ks: Array = s.crops.keys().filter(func(k): return FISH.has(k) and int(s.crops[k]) > 0)
	ks.sort_custom(func(a, b): return item_sell(a) > item_sell(b)); var x: int = fish_sold_today(); var out := {}
	for k in ks:
		var v := 0.0
		for i in int(s.crops[k]):
			var edge := 0
			for st in FISH_CURVE:
				edge += int(st[0])
				if x < edge: v += float(item_sell(k)) * float(st[1]); break
			x += 1
		out[k] = v
	return out

func crop_worth() -> int:
	var t := 0
	var fsp: Dictionary = fish_split()
	for k in fsp: t += int(fsp[k])
	for k in s.crops:
		if fsp.has(k): continue
		var n: int = int(s.crops[k])
		t += n * item_sell(k)
		if s.q.has(k):
			var sv: int = int(s.q[k][0]); var gd: int = int(s.q[k][1]); var ir: int = int(s.q[k][2]) if s.q[k].size() > 2 else 0
			ir = mini(ir, n); gd = mini(gd, n - ir); sv = mini(sv, n - ir - gd)
			t += int(float(item_sell(k)) * (0.25 * sv + 0.5 * gd + 1.0 * ir))
	return t

# ---------------------------------------------------------------- animals
func animal_price(k: String, young: bool) -> int:
	return int(float(ANIMALS[k].cost) * (0.55 if young else 1.0))

func buy_animal(k: String, sheet: String = "", young: bool = false) -> bool:
	var price := animal_price(k, young)
	if s.herd.size() >= capacity() or s.gold < price: return false
	s.gold -= price
	var pens := int(s.get("ranch", 0)) + 1
	var pen: int = outdoor_count() % pens if outdoor_count() < outdoor_cap() else 3
	s.herd.append({"k": k, "fed": false, "ready": false, "pet": false, "love": 0, "sh": sheet, "yg": young, "age": 0, "pen": pen})
	return true

func feed_animal(i: int) -> bool:
	var a: Dictionary = s.herd[i]
	if a.fed or int(s.feed) <= 0: return false
	s.feed -= 1; a.fed = true; a.love += 1
	return true

func collect_animal(i: int) -> String:
	var a: Dictionary = s.herd[i]
	if not a.ready: return ""
	a.ready = false
	var p: String = ANIMALS[a.k].prod
	inv_add("crops", p)
	xp_add("farm", 5)
	var qt := animal_quality(a)
	if qt >= 0: add_q(p, qt)
	return p

func fish_in(k: String) -> bool:
	return not FISH[k].has("se") or season() in FISH[k].se

const BDAYS := {"dani": 9, "fenn": 13, "tolly": 17, "ashe": 21, "bree": 26, "wick": 30, "marta": 35, "wren": 41, "brann": 45, "odo": 50}
var msgs: Array = []

func is_bday(id: String) -> bool:
	return BDAYS.has(id) and day_of_year() == int(BDAYS[id])

func is_fair() -> bool:
	return int(s.day) % 7 == 0

func collection_ids() -> Array:
	var a: Array = []
	a.append_array(CROPS.keys()); a.append_array(FISH.keys()); a.append_array(PRODUCTS.keys())
	return a

func col_mark(id: String) -> void:
	if not s.has("col"): s["col"] = {}
	if s.col.has(id) or not (CROPS.has(id) or FISH.has(id) or PRODUCTS.has(id)): return
	s.col[id] = true
	var n: int = s.col.size()
	msgs.append("Collection: %s (%d/%d)." % [id.replace("_", " "), n, collection_ids().size()])
	var rw := {5: 100, 10: 250, 18: 500, 26: 1000}
	if rw.has(n):
		s.gold += rw[n]; msgs.append("Collection milestone! +%dg." % rw[n])

func hw_refresh() -> void:
	if not s.has("hw"): s["hw"] = {"day": -1, "list": []}
	if int(s.hw.day) == int(s.day): return
	var r := RandomNumberGenerator.new()
	r.seed = int(s.day) * 4421 + 5
	var who := NPCS.keys()
	var pool: Array = []
	for c in CROP_ORDER:
		if season() in CROPS[c].se: pool.append(c)
	for f in FISH:
		if fish_in(f) and f != "goldfin" and not bool(FISH[f].get("leg", false)) and not bool(FISH[f].get("tide", false)): pool.append(f)
	pool.append("ore")
	var list: Array = []
	for i in 3:
		var it: String = pool[r.randi() % pool.size()]
		var n: int = 1 + r.randi() % 3
		var unit: int = 30 if it == "ore" else item_sell(it)
		list.append({"who": who[r.randi() % who.size()], "it": it, "n": n, "pay": int(unit * n * 1.5) + 25, "done": false})
	s.hw = {"day": int(s.day), "list": list}

# ---- crab pots: set at the pond or the sea, they fill overnight
const POT_COST := 80
const POT_MAX := 4
const POT_HOLD := 10
func pot_n(spot: String) -> int: return int(s.get("pot_n", {}).get(spot, 0))
func pot_waiting(spot: String) -> int: return (s.get("pot_c", {}).get(spot, []) as Array).size()
func pot_set(spot: String) -> String:
	if pot_n(spot) >= POT_MAX: return "Only %d pots fit here." % POT_MAX
	if not inv_take("seeds", "crab_pot"): return "No crab pots. Buy one from Marta."
	if not s.has("pot_n"): s["pot_n"] = {}
	s["pot_n"][spot] = pot_n(spot) + 1
	return "Set a crab pot. Check back tomorrow."
func pot_collect(spot: String) -> Array:
	var got: Array = []
	if not s.has("pot_c"): return got
	var pr := RandomNumberGenerator.new(); pr.randomize()
	for id in s["pot_c"].get(spot, []):
		inv_add("crops", id); fish_note(id); catch_note(id, fish_size(id, pr)); got.append(id)
	s["pot_c"][spot] = []
	return got
func pot_catch(spot: String, r: RandomNumberGenerator) -> String:
	if r.randf() < 0.5 + 0.15 * luck(): return "crab" if spot == "sea" else "crayfish"
	return fish_roll(r, spot == "sea")
func pot_night() -> void:
	var r := RandomNumberGenerator.new(); r.randomize()
	for spot in s.get("pot_n", {}):
		if not s.has("pot_c"): s["pot_c"] = {}
		if not s["pot_c"].has(spot): s["pot_c"][spot] = []
		for i in pot_n(spot):
			if (s["pot_c"][spot] as Array).size() < POT_HOLD: s["pot_c"][spot].append(pot_catch(spot, r))


# Something snagged on the line besides the fish. The odds rise with the day's luck, your rod and
# your fishing skill - the same "there is more down there" pull Stardew's treasure chests give.
const FISH_TREASURE := ["geode", "ancient_coin", "amber_shard", "glass_orb"]
func fish_treasure(r: RandomNumberGenerator, rod_tier: int) -> String:
	var chance: float = 0.05 + 0.025 * float(rod_tier) + 0.004 * float(skill("fish")) + 0.08 * luck()
	if r.randf() > clampf(chance, 0.01, 0.35): return ""
	if r.randf() < 0.45:
		var coins: int = 40 + r.randi() % (60 + 20 * rod_tier)
		s.gold += coins; stat_add("fish_treasure")
		return "a waterlogged purse, %dg" % coins
	var it: String = FISH_TREASURE[r.randi() % FISH_TREASURE.size()]
	inv_add("crops", it); stat_add("fish_treasure")
	return item_name(it)

func fish_ok(k: String, sea: bool) -> bool:
	if bool(FISH[k].get("pot", false)) or bool(FISH[k].get("leg", false)) or bool(FISH[k].get("tide", false)): return false
	if bool(FISH[k].get("sea", false)) != sea: return false
	if k == "lanternfin" and not flag_get("lantern_lit"): return false
	return fish_in(k)

# Thistledown millpond: still water only. Carp and tench like it; the mirror carp is the pond's
# own trophy, and bites better once Tolly's story is done.
const POND_FISH := {"carp": 26.0, "tench": 16.0, "rudd": 18.0, "roach": 20.0, "perch": 14.0, "mirrorcarp": 6.0}
func fish_roll_pond(rng: RandomNumberGenerator) -> String:
	var tot := 0.0
	var w := {}
	for k in POND_FISH:
		if not fish_in(k): continue
		var wk: float = float(POND_FISH[k]) * (2.0 if k == "mirrorcarp" and flag_get("mirror_done") else 1.0)
		w[k] = wk; tot += wk
	var r := rng.randf() * tot
	for k in w:
		r -= float(w[k])
		if r <= 0.0: return k
	return "carp"

func fish_roll(rng: RandomNumberGenerator, sea: bool = false) -> String:
	var tot := 0.0
	for k in FISH:
		if fish_ok(k, sea): tot += float(FISH[k].w)
	var r := rng.randf() * tot
	for k in FISH:
		if not fish_ok(k, sea): continue
		r -= float(FISH[k].w)
		if r <= 0.0: return k
	return "sardine" if sea else "minnow"

# Harbour Lantern: a pier south of the Cinder Stair, sea fishing, a ferry to Lantern Isle that needs mending, and a dark lantern to light
const FERRY_COST := 400
const ISLE_CHEST_GOLD := 500

func ferry_fixed() -> bool:
	return flag_get("ferry_fix")

func ferry_mend() -> String:
	if ferry_fixed(): return "The ferry is already seaworthy."
	if int(s.gold) < FERRY_COST: return "Odo needs %dg of timber and tar." % FERRY_COST
	s.gold -= FERRY_COST; s.flags["ferry_fix"] = true
	return "Odo and you caulk the hull together. The ferry floats!"

func lantern_light() -> String:
	if flag_get("lantern_lit"): return "The lantern already burns."
	s.flags["lantern_lit"] = true
	return "The Harbour Lantern flares gold. Something stirs beneath the water."

func isle_chest() -> String:
	if flag_get("isle_chest"): return "The chest is empty now."
	s.flags["isle_chest"] = true; s.gold += ISLE_CHEST_GOLD
	inv_add("crops", "pearl", 2)
	return "Inside: %dg and two pearls!" % ISLE_CHEST_GOLD

# ---------------------------------------------------------------- beyond the hedge (v0.44)
# Three places that open the valley out: Thistledown Pasture (the herd's summer grazing, a
# millpond and the season's show), the Old Quarry up the pass (surface mining and the seam),
# and Hesper's Old Seed House (the crop ledger and heirloom strains). Storylines in stories.gd.
const ITEM_ICON := {"quarry_charge": "pk_sacks", "pearl": "g_m_glass",
	"spring_water": "g_m_glass", "bait_dawnkoi": "tf_flower", "bait_lionmane": "f_i_herring", "bait_millqueen": "tf_nut", "bait_frostfin": "tf_holly"}

# ---- seed ledger and heirloom strains
const HEIR_EXTRA := 0.20      # chance of a spare crop at harvest
const HEIR_Q := 0.05          # added to the quality roll
func seedbank() -> Dictionary:
	if not s.has("seedbank") or typeof(s.seedbank) != TYPE_DICTIONARY: s["seedbank"] = {}
	return s.seedbank

func heir(crop: String) -> bool:
	return seedbank().has(crop)

func heir_bonus(crop: String) -> String:
	if not heir(crop) or randf() >= HEIR_EXTRA: return ""
	inv_add("crops", crop)
	return " Heirloom strain: +1 %s." % crop

func ledger_open() -> bool:
	return flag_get("seedhouse_open")

func ledger_count() -> int:
	return seedbank().size()

func ledger_can(crop: String) -> bool:
	return CROPS.has(crop) and not heir(crop) and crops_of(crop) > 0

func ledger_donate(crop: String) -> String:
	if not ledger_can(crop): return "Nothing to lay in the ledger."
	inv_take("crops", crop)
	seedbank()[crop] = int(s.day)
	xp_add("farm", 12)
	var msg := "%s laid in Hesper's ledger. It will grow as an heirloom strain from now on. (%d/%d)" % [crop.capitalize(), seedbank().size(), CROPS.size()]
	var st := St.bump("ledger")
	if st != "": msg += "\n" + st
	return msg

func seed_cost(c: String) -> int:
	var base: int = int(CROPS[c].seed)
	return int(round(float(base) * 0.8)) if flag_get("seed_keeper") else base

# ---- produce quality follows love: fed, petted, grazed animals give better milk and eggs
const LOVE_Q := [10, 20, 32]  # silver / gold / iridium thresholds
func animal_quality(a: Dictionary) -> int:
	var lv: int = int(a.get("love", 0))
	var r := randf()
	if lv >= LOVE_Q[2] and r < 0.35: return 2
	if lv >= LOVE_Q[1] and r < 0.55: return 1
	if lv >= LOVE_Q[0] and r < 0.60: return 0
	return -1

func love_band(a: Dictionary) -> String:
	var lv: int = int(a.get("love", 0))
	if lv >= LOVE_Q[2]: return "devoted (iridium produce)"
	if lv >= LOVE_Q[1]: return "fond of you (gold produce)"
	if lv >= LOVE_Q[0]: return "content (silver produce)"
	return "wary"

# ---- grazing: turn the herd out at Thistledown and they feed themselves, and love you for it
func graze_block() -> String:
	if s.herd.is_empty(): return "You have no animals to turn out."
	if int(s.get("graze", -1)) == int(s.day): return "The herd is already out at grass today."
	if int(s.wx) == 2: return "Not in this storm. They'd scatter."
	if season() == 3: return "The pasture's under snow. They'll stay in the barn till spring."
	# a dog to bring them home means you can send them out later in the day
	if dog_herds():
		if float(s.time) > 17.0: return "Too late even for %s to bring them home before dark. Try before 5pm." % dog_name()
	elif float(s.time) > 14.0: return "Too late in the day to drive them out. Try before 2pm."
	return ""

# ---- the dog's work (v0.46). Herding from the day you bring a dog home: turn the herd out from anywhere on
# the farm, until 5pm, and the dog brings them back. Collecting once it's inseparable (love 17+): each
# morning it gathers what every animal made into the basket by the paddock trough.
const DOG_COLLECT_LOVE := 17

func dog() -> int:
	var best := -1
	for i in pets().size():
		if String(pets()[i].k) == "puppy" and (best < 0 or int(pets()[i].love) > int(pets()[best].love)): best = i
	return best

func dog_herds() -> bool:
	return dog() >= 0

func dog_collects() -> bool:
	return dog() >= 0 and int(pets()[dog()].love) >= DOG_COLLECT_LOVE

func dog_name() -> String:
	return String(pets()[dog()].name) if dog() >= 0 else "the dog"

func basket() -> Dictionary:
	if not s.has("basket"): s["basket"] = {}
	return s.basket

func basket_count() -> int:
	var n := 0
	for k in basket(): n += int(basket()[k])
	return n

# everything in the basket into the bag, qualities and all
func basket_take() -> int:
	var n := 0
	for k in basket():
		s.crops[k] = int(s.crops.get(k, 0)) + int(basket()[k]); n += int(basket()[k])
	s.basket = {}
	return n

# the dog's morning round: what's ready goes into the basket instead of waiting for you
func dog_collect(news: Array) -> void:
	if not dog_collects(): return
	var before: Dictionary = s.crops.duplicate()
	var nc := 0
	for ai in s.herd.size():
		if s.herd[ai].ready and collect_animal(ai) != "": nc += 1
	if nc == 0: return
	var got: Array = []
	for k in s.crops.keys():
		var dlt: int = int(s.crops[k]) - int(before.get(k, 0))
		if dlt <= 0: continue
		basket()[k] = int(basket().get(k, 0)) + dlt
		got.append("%d %s" % [dlt, item_name(k).to_lower()])
		if before.has(k): s.crops[k] = int(before[k])
		else: s.crops.erase(k)
	news.append("%s did the rounds at dawn: %s, in the basket by the paddock trough." % [dog_name(), ", ".join(got)])

func graze_send() -> String:
	var b := graze_block()
	if b != "": return b
	s.graze = int(s.day)
	stat_add("grazed")
	return "You drive the herd out to Thistledown. They'll feed themselves today and come home happy."

func grazing_today() -> bool:
	return int(s.get("graze", -1)) == int(s.day)

# ---- The Thistledown Show: day 6 of every season but winter, Bree judges the herd
const SHOW_DAY := 6
const SHOW_PRIZE := [400, 200, 80]
const SHOW_RIBBON := ["blue", "red", "white"]
func show_today() -> bool:
	return day_of_season() == SHOW_DAY and season() != 3

func show_key() -> String:
	return "%d_%d" % [year_of(), season()]

func show_entered() -> bool:
	return s.get("shows", {}).has(show_key())

func show_score() -> Dictionary:
	# best single animal (love, capped) + variety of the herd + quality of what they make
	var best := 0
	var best_a := {}
	var kinds := {}
	for a in s.herd:
		if a.get("yg", false): continue
		kinds[a.k] = true
		var lv: int = mini(int(a.get("love", 0)), 40)
		if lv > best or best_a.is_empty(): best = lv; best_a = a
	var sc: int = best + 4 * kinds.size()
	return {"score": sc, "a": best_a, "kinds": kinds.size()}

func show_enter() -> Dictionary:
	if not show_today(): return {"ok": false, "text": "The show is on day %d of spring, summer and autumn." % SHOW_DAY}
	if show_entered(): return {"ok": false, "text": "You've already shown this season. Bree's judged you."}
	var r := show_score()
	if (r.a as Dictionary).is_empty(): return {"ok": false, "text": "You need a grown animal to enter."}
	var tier: int = 0 if int(r.score) >= 36 else (1 if int(r.score) >= 20 else 2)
	if not s.has("shows"): s["shows"] = {}
	s.shows[show_key()] = tier
	s.gold = int(s.gold) + SHOW_PRIZE[tier]
	add_friend("bree", 6 - tier * 2)
	stat_add("ribbons_" + SHOW_RIBBON[tier])
	var a: Dictionary = r.a
	var nm: String = String(a.get("name", "your " + String(a.k)))
	return {"ok": true, "tier": tier, "text": "Bree pins a %s ribbon on %s. (score %d: love %d, %d kinds in your herd)  +%dg" % [SHOW_RIBBON[tier], nm, int(r.score), mini(int(a.get("love", 0)), 40), int(r.kinds), SHOW_PRIZE[tier]]}

# ---- the Old Quarry: nine faces that come back every morning, and the seam
const QUARRY_N := 9
const QUARRY_KINDS := {
	"stone": {"n": "loose stone", "node": "g_n_stone", "tier": 0, "en": 2.0},
	"copper": {"n": "copper face", "node": "g_n_copper", "tier": 0, "en": 2.5},
	"iron": {"n": "iron face", "node": "g_n_iron", "tier": 1, "en": 3.0},
	"gold": {"n": "gold face", "node": "g_n_gold", "tier": 2, "en": 3.5},
	"obsid": {"n": "obsidian knot", "node": "g_n_obsid", "tier": 3, "en": 4.0}}
const CHARGE_COST := 60

func quarry_open() -> bool:
	# the bridge is up once Brann's crew has had its day (stage 3 of his story) or the story is done
	if flag_get("quarry_bridge"): return true
	var stt: String = St.status("quarry")
	return stt == "done" or (stt == "active" and St.stage_i("quarry") >= 3)

func quarry_kind(i: int) -> String:
	# the quarry reshuffles itself overnight, richer the deeper the faces sit (the high indices)
	var h: int = abs(hash(Vector2i(int(s.day), i))) % 100
	var deep: int = i / 3
	if h < 6 + deep * 6: return "obsid"
	if h < 18 + deep * 8: return "gold"
	if h < 42 + deep * 8: return "iron"
	if h < 74: return "copper"
	return "stone"

func quarry_ready(i: int) -> bool:
	return int(s.get("qn", {}).get(str(i), -1)) != int(s.day)

func quarry_mine(i: int, pick_tier: int, r: RandomNumberGenerator) -> String:
	if not quarry_ready(i): return "Picked clean. It'll be back tomorrow."
	var k := quarry_kind(i)
	var qk: Dictionary = QUARRY_KINDS[k]
	if pick_tier < int(qk.tier): return "Your pick just skids off the %s. You need a %s." % [qk.n, String(TOOL_NAMES[4][int(qk.tier)]).to_lower()]
	if not spend(float(qk.en)): return "Too tired to swing a pick."
	if not s.has("qn"): s["qn"] = {}
	s.qn[str(i)] = int(s.day)
	var bonus: int = int(pstat("ore"))
	var out := ""
	# every face gives stone as well as its own yield; the loose-stone faces give the most
	var st: int = (6 + r.randi() % 3) if k == "stone" else (2 + r.randi() % 3)
	if season() == 3: st = int(round(float(st) * WINTER_STONE))   # frost splits the rock
	if flag_get("eighth_done"): st += 1      # the masons' mark
	stone_add(st)
	match k:
		"stone":
			var g := 1 if r.randf() < 0.22 + 0.03 * float(skill("mine")) + (0.15 if season() == 3 else 0.0) else 0
			if g > 0: inv_add("crops", "geode")
			out = "Loose stone: %d stone, and %s." % [st, "a geode in it" if g > 0 else "nothing in it but dust"]
		"copper":
			var n := 1 + r.randi() % 2 + bonus
			s.ore += n; out = "You break the copper face: %d ore." % n
		"iron":
			var n2 := 2 + r.randi() % 3 + bonus
			s.ore += n2; out = "The iron face comes away in slabs: %d ore." % n2
		"gold":
			var n3 := 3 + r.randi() % 3 + bonus
			s.ore += n3
			var bar := r.randf() < 0.30
			if bar: s.bars = int(s.bars) + 1
			out = "Gold-streaked stone: %d ore%s." % [n3, " and a bar's worth of clean metal" if bar else ""]
		"obsid":
			var gn := 1 + r.randi() % 2
			inv_add("crops", "geode", gn)
			var cr := r.randf() < 0.20 + 0.04 * luck()
			if cr: inv_add("crops", "ember_crystal")
			out = "The obsidian knot cracks open: %d geode%s%s." % [gn, "" if gn == 1 else "s", " and an ember crystal" if cr else ""]
	xp_add("mine", 3 + int(qk.tier) * 2)
	stat_add("quarried")
	if k != "stone": out += "  +%d stone." % st
	return out

# the seam: one glowing face a day, opened only with Brann's charges
func seam_ready() -> bool:
	return flag_get("quarry_charges") and int(s.get("seam", -1)) != int(s.day)

func charge_buy() -> String:
	if not flag_get("quarry_charges"): return "Brann hasn't any charges to spare yet."
	if int(s.gold) < CHARGE_COST: return "A charge costs %dg." % CHARGE_COST
	if not pack_unbounded and not pack_fits("crops", "quarry_charge"): return "Your backpack is full. Make room first."
	s.gold -= CHARGE_COST; inv_add("crops", "quarry_charge")
	return "Brann wraps a quarry charge in oilcloth. (%d in your bag)" % crops_of("quarry_charge")

func seam_blast(r: RandomNumberGenerator) -> String:
	if not flag_get("quarry_charges"): return "The seam glows. You'll need Brann's help to open it."
	if not seam_ready(): return "The seam's spent for today. It glows again by morning."
	if crops_of("quarry_charge") <= 0: return "You need a quarry charge. Brann sells them."
	inv_take("crops", "quarry_charge")
	s.seam = int(s.day)
	var ore := 6 + r.randi() % 5 + int(pstat("ore")) * 2
	var geo := 1 + r.randi() % 3
	s.ore += ore; inv_add("crops", "geode", geo)
	var extra := ""
	if r.randf() < 0.22 + 0.05 * luck(): inv_add("crops", "ember_crystal"); extra = ", an ember crystal"
	if r.randf() < 0.35: s.bars = int(s.bars) + 2; extra += ", two clean bars"
	xp_add("mine", 25)
	stat_add("seams")
	return "BOOM. The seam opens like a book: %d ore, %d geode%s%s." % [ore, geo, "" if geo == 1 else "s", extra]

# ---- the stray: hay at the pasture post, once a day while her story wants it
func stray_hay_ok() -> String:
	if St.stage("stray").get("key", "") != "stray_hay": return "There's an old post here, gnawed at the bottom."
	if int(s.get("stray_hay_day", -1)) == int(s.day): return "You've left hay today. She'll come for it after dark."
	if int(s.feed) <= 0: return "You've no hay. Buy animal feed from Bree."
	return ""

func stray_hay() -> String:
	var b := stray_hay_ok()
	if b != "": return b
	s.feed -= 1; s.stray_hay_day = int(s.day)
	var m := St.bump("stray_hay")
	return "You leave an armful of hay by the post and walk away without looking back." + ("\n" + m if m != "" else "")

# ---------------------------------------------------------------- the daily stall and Wren's herbarium (v0.47)
# The stall on the village plaza: a different villager minds it each day and wants three things,
# paying half again for up to five of each. Selling to them counts as a small kindness. On festival
# day it wants five, and takes up to eight. It also sells next season's seeds early, and in winter,
# young animals a little cheaper. Missing a day costs nothing: there's a new list tomorrow.
const STALL_PAY := 1.5
const STALL_CAP := 5
const STALL_FEST_CAP := 8
const STALL_HOURS := [8.0, 17.0]
const STALL_PRODUCTS := ["egg", "duck_egg", "milk", "goat_milk", "wool", "truffle", "honey", "cheese_milk", "cloth_wool"]
const STALL_ANIMALS := ["hen", "duck", "sheep", "goat"]

func stall_open() -> bool:
	return float(s.time) >= STALL_HOURS[0] and float(s.time) < STALL_HOURS[1] and int(s.wx) != 2

func stall_keepers() -> Array:
	var out: Array = []
	for id in NPCS:
		if id == "dani" or bool(NPCS[id].get("indoor", false)): continue
		out.append(id)
	return out

# a different villager every day: steps of 3 through the list, never the same two days running
func stall_keeper() -> String:
	var ks := stall_keepers()
	if ks.is_empty(): return ""
	return String(ks[(int(s.day) * 3) % ks.size()])

func stall_rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("stall:%d" % int(s.day))
	return r

# everything someone might plausibly bring to market this season
func stall_pool() -> Array:
	var pool: Array = []
	for c in CROP_ORDER:
		if season() in (CROPS[c].se as Array): pool.append(c)
	for k in FORAGE:
		if season() in (FORAGE[k].se as Array) and not bool(FORAGE[k].get("beach", false)): pool.append(k)
	for k in FISH:
		if not bool(FISH[k].get("tide", false)) and int(FISH[k].get("rd", 1)) <= 2 and fish_in(k): pool.append(k)
	for k in STALL_PRODUCTS: pool.append(k)
	for c in CROP_ORDER:
		if season() in (CROPS[c].se as Array) and int(CROPS[c].sell) >= 30: pool.append("jam_" + c)
	return pool

func stall_wants() -> Array:
	var pool := stall_pool()
	if pool.is_empty(): return []
	var r := stall_rng()
	var n: int = 5 if fest_key() != "" else 3
	var out: Array = []
	# the keeper asks for something they love, when the season has one
	var keeper := stall_keeper()
	var loved: Array = []
	for it in pool:
		if gift_taste(keeper, it) == "love": loved.append(it)
	if not loved.is_empty(): out.append(loved[r.randi() % loved.size()])
	var guard := 0
	while out.size() < n and guard < 200:
		guard += 1
		var it2: String = pool[r.randi() % pool.size()]
		if not out.has(it2) and gift_taste(keeper, it2) != "hate": out.append(it2)
	return out

func stall_state() -> Dictionary:
	if not s.has("stall") or int(s.stall.get("day", -1)) != int(s.day): s["stall"] = {"day": int(s.day), "sold": {}}
	return s.stall

func stall_cap() -> int:
	return STALL_FEST_CAP if fest_key() != "" else STALL_CAP

func stall_left(it: String) -> int:
	return maxi(0, stall_cap() - int(stall_state().sold.get(it, 0)))

func stall_price(it: String) -> int:
	return int(round(float(item_sell(it)) * STALL_PAY))

# sells as many as you have, up to what the stall still wants today
func stall_sell(it: String) -> String:
	if not stall_open(): return "The stall's shut."
	if not stall_wants().has(it): return "%s isn't after that today." % NPCS[stall_keeper()].n
	var n: int = mini(int(s.crops.get(it, 0)), stall_left(it))
	if n <= 0: return ("You haven't any %s." % item_name(it).to_lower()) if stall_left(it) > 0 else "They've had all the %s they need today." % item_name(it).to_lower()
	inv_take("crops", it, n)
	var g: int = n * stall_price(it)
	s.gold += g
	stall_state().sold[it] = int(stall_state().sold.get(it, 0)) + n
	add_friend(stall_keeper(), 2)
	stat_add("stall_sold", n)
	return "Sold %d %s for %dg. %s looks pleased." % [n, item_name(it).to_lower(), g, String(NPCS[stall_keeper()].n).split(" ")[0]]

# next season's seeds, a season early (Marta only sells what's in season)
func stall_seeds() -> Array:
	var ns: int = (season() + 1) % 4
	var out: Array = []
	for c in CROP_ORDER:
		if ns in (CROPS[c].se as Array) and not season() in (CROPS[c].se as Array): out.append(c)
	return out

func stall_seed_price(c: String) -> int:
	return int(round(float(seed_cost(c)) * 1.25))

func stall_buy_seed(c: String) -> String:
	if not stall_seeds().has(c): return "Not today."
	var p: int = stall_seed_price(c)
	if int(s.gold) < p: return "Not enough gold."
	if not pack_unbounded and not pack_fits("seeds", c): return "Your backpack is full. Make room first."
	s.gold -= p; inv_add("seeds", c)
	return "Bought a %s seed for next season. (%d in your bag)" % [c, int(s.seeds.get(c, 0))]

func stall_animal_price(k: String) -> int:
	return int(round(float(animal_price(k, true)) * 0.9))

func stall_buy_animal(k: String) -> String:
	if season() != 3: return "Young animals come to market in winter."
	if s.herd.size() >= capacity(): return "You've no room for another."
	var p: int = stall_animal_price(k)
	if int(s.gold) < p: return "Not enough gold."
	var full: int = animal_price(k, true)
	if not buy_animal(k, "", true): return "Not enough gold."
	s.gold += full - p
	return "A young %s, ready for spring. (%dg)" % [k, p]

# ---- Wren's herbarium: four seasonal sets of five, pressed into Wren's book one specimen at a time
const HERB_SETS := [
	{"n": "Spring", "items": ["leek", "dandelion", "bogbean", "berry", "orchardmint"], "reward": "seeds", "d": "a packet of summer seeds (6 grapes, 6 cucumber)"},
	{"n": "Summer", "items": ["spiceberry", "sweetpea", "fenglass", "bramblehoney", "bf_monarch"], "reward": "sell", "d": "forage sells for 10% more, for good"},
	{"n": "Autumn", "items": ["mushroom", "hazelnut", "quince", "bf_admiral", "bf_luna"], "reward": "dbl", "d": "forage spots give double 15% more often"},
	{"n": "Winter", "items": ["holly", "winterroot", "marshcap", "crabapple", "reedmace"], "reward": "gold", "d": "600g from Wren's honey money"}]

func herbarium() -> Dictionary:
	if not s.has("herb"): s["herb"] = {}
	return s.herb

func herb_count() -> int:
	return herbarium().size()

func herb_total() -> int:
	return HERB_SETS.size() * 5

func herb_set_of(it: String) -> int:
	for i in HERB_SETS.size():
		if (HERB_SETS[i].items as Array).has(it): return i
	return -1

func herb_set_done(i: int) -> bool:
	for it in HERB_SETS[i].items:
		if not herbarium().has(it): return false
	return true

func herb_wants() -> Array:
	var out: Array = []
	for st in HERB_SETS:
		for it in st.items:
			if not herbarium().has(it): out.append(it)
	return out

func herb_press(it: String) -> String:
	var si := herb_set_of(it)
	if si < 0 or herbarium().has(it): return "Wren already has that one."
	if crops_of(it) <= 0: return "You haven't one to give."
	if not inv_take("crops", it):
		for q in ["_s", "_g"]:
			if inv_take("crops", it + q): break
	herbarium()[it] = int(s.day)
	add_friend("wren", 3)
	var out := "Wren presses the %s between two sheets of blotting paper. (%d/%d)" % [item_name(it).to_lower(), herb_count(), herb_total()]
	if herb_set_done(si):
		var st: Dictionary = HERB_SETS[si]
		match String(st.reward):
			"seeds": inv_add("seeds", "grapes", 6); inv_add("seeds", "cucumber", 6)
			"sell": set_flag("herb_sell")
			"dbl": set_flag("herb_dbl")
			"gold": s.gold += 600
		out += "  The %s page is full: %s!" % [String(st.n).to_lower(), String(st.d)]
	if herb_count() == herb_total():
		set_flag("herbarium_done"); add_friend("wren", 25)
		out += "  Wren closes the book and holds it for a long moment. Every page is full."
	stat_add("herb")
	return out

# ---------------------------------------------------------------- the winter half and the Valley Record (v0.48)
# Winter is building season: frost splits the quarry rock (half as much stone again) and anything
# built of stone costs a quarter less of it. The barn is where animal life happens (births, and Wick's
# warmest check-up of the year).
const WINTER_STONE := 1.5
const WINTER_BUILD := 0.75

func build_stone(n: int) -> int:
	if season() == 3 and n > 1: return int(ceil(float(n) * WINTER_BUILD))
	return n

# ---- Bree's stud book: every kind of animal raised to devoted, and a blue ribbon
func stud() -> Dictionary:
	if not s.has("stud"): s["stud"] = {}
	return s.stud

func stud_mark() -> void:
	for a in s.herd:
		if not bool(a.get("yg", false)) and int(a.get("love", 0)) >= int(LOVE_Q[2]) and not stud().has(String(a.k)):
			stud()[String(a.k)] = int(s.day)

func stud_blue() -> bool:
	for k in s.get("shows", {}):
		if int(s.shows[k]) == 0: return true
	return false

func stud_count() -> int:
	return stud().size() + (1 if stud_blue() else 0)

func stud_total() -> int:
	return ANIMALS.size() + 1

func fish_caught() -> int:
	var n := 0
	for k in FISH:
		if s.get("catch", {}).has(k): n += 1
	return n

# ---- the Valley Record: one number for everything the valley has to offer. Books 40, hearts 20,
# skills 15, storylines 10, the Descent 15. The card collection is left out: 528 cards would swamp it.
func valley_parts() -> Array:
	var hh := 0
	var hn := 0
	for id in NPCS:
		if id == "dani": continue
		hh += mini(10, hearts(id)); hn += 10
	var sk := 0
	for k in SKILLS: sk += mini(10, skill(k))
	var stn := 0
	for id2 in St.ORDER:
		if St.status(id2) == "done": stn += 1
	var nrel := 0
	for k2 in RELIC_ORDER:
		if museum().has(k2): nrel += 1
	return [
		{"n": "Hesper's ledger", "have": seedbank().size(), "of": CROPS.size(), "w": 8.0},
		{"n": "Wren's herbarium", "have": herb_count(), "of": herb_total(), "w": 8.0},
		{"n": "Fenn's catalogue", "have": nrel + secrets_found() + stars_seen(), "of": RELIC_ORDER.size() + secrets_total() + CONSTELLATIONS.size(), "w": 8.0},
		{"n": "Bree's stud book", "have": stud_count(), "of": stud_total(), "w": 8.0},
		{"n": "Tolly's catch log", "have": fish_caught(), "of": FISH.size(), "w": 8.0},
		{"n": "Hearts", "have": hh, "of": hn, "w": 17.0},
		{"n": "Skills", "have": sk, "of": SKILLS.size() * 10, "w": 13.0},
		{"n": "Storylines", "have": stn, "of": St.ORDER.size(), "w": 10.0},
		{"n": "Valley works", "have": works_done(), "of": WORK_ORDER.size(), "w": 5.0},
		{"n": "The Descent's guardians", "have": mini(8, int(s.get("bosses", 0))), "of": 8, "w": 15.0}]

func valley_pct() -> float:
	var t := 0.0
	for p in valley_parts(): t += float(p.w) * clampf(float(p.have) / float(maxi(1, int(p.of))), 0.0, 1.0)
	return t

# ---------------------------------------------------------------- the catch log, the legendaries and the fish pond (v0.49)
# a typical length in cm for each species. A catch rolls around it, and Tolly's catch log keeps your biggest.
const FISH_CM := {"pupfish": 8, "mirrorback": 34, "sunscale": 41, "chalkdace": 18, "stoneperch": 32, "oldswimmer": 58, "vendace": 22, "char": 42, "skyfin": 34, "mudloach": 16, "glasseel": 48, "moonbream": 30, "lampeye": 26, "blenny": 12, "wrasse": 30, "boxfish": 20, "pipefish": 28, "crescentfin": 24, "minnow": 7, "carp": 45, "perch": 25, "trout": 40, "pike": 80, "goldfin": 30, "bass": 40, "sunfish": 18,
	"salmon": 70, "eel": 60, "icefish": 25, "sardine": 18, "herring": 28, "mackerel": 35, "squid": 40, "seabass": 55,
	"lobster": 35, "tuna": 140, "lanternfin": 45, "crayfish": 10, "crab": 18, "roach": 22, "rudd": 24, "gudgeon": 13,
	"tench": 45, "grayling": 38, "burbot": 50, "mirrorcarp": 60, "mooneye": 32, "pollack": 55, "gurnard": 35,
	"halibut": 120, "anglerfish": 90, "prawn": 9, "whelk": 8, "dawnkoi": 95, "lionmane": 70, "millqueen": 130, "frostfin": 110}
# the order Tolly's catch log lists them in: river and pond, sea, pots, then the four legends
const LOG_ORDER := ["minnow", "roach", "rudd", "gudgeon", "perch", "carp", "tench", "bass", "sunfish", "trout", "grayling",
	"salmon", "pike", "eel", "icefish", "burbot", "mirrorcarp", "mooneye", "goldfin",
	"sardine", "herring", "mackerel", "pollack", "gurnard", "squid", "seabass", "halibut", "tuna", "anglerfish", "lanternfin",
	"crayfish", "crab", "prawn", "whelk", "lobster", "blenny", "wrasse", "boxfish", "pipefish", "crescentfin", "vendace", "char", "skyfin", "mudloach", "glasseel", "moonbream", "lampeye", "chalkdace", "stoneperch", "oldswimmer", "pupfish", "mirrorback", "sunscale", "dawnkoi", "lionmane", "millqueen", "frostfin"]

# water: "pond" the village pond, "sea" the pier and the isle, "mill" the Thistledown millpond.
# koi: which swimming sprite shows it (0 orange, 1 dark, 2 silver, 3 red dragon, 4 cyan dragon)
const LEGENDS := {
	"dawnkoi": {"water": "pond", "se": 0, "story": "leg_dawn", "koi": 0, "hours": [6.0, 9.0], "where": "the village pond"},
	"lionmane": {"water": "sea", "se": 1, "story": "leg_lion", "koi": 1, "hours": [18.0, 21.0], "where": "the harbour"},
	"millqueen": {"water": "mill", "se": 2, "story": "leg_queen", "koi": 3, "hours": [6.0, 11.0], "where": "the millpond"},
	"frostfin": {"water": "mill", "se": 3, "story": "leg_frost", "koi": 4, "hours": [6.0, 20.0], "where": "the ice hole"},
}
const BAIT := {"bait_dawnkoi": "Blossom dough", "bait_lionmane": "Harbour chum", "bait_millqueen": "Gran's paste", "bait_frostfin": "Frost lure"}
const LEG_REPEAT := 0.04       # once a hunt is done, the chance a bite in the right water and season is the legend again
const LURE_BITE := 0.8         # Tolly's lure, for finishing the catch log: every bite wait x0.8

func fish_size(id: String, r: RandomNumberGenerator) -> int:
	var base: float = float(FISH_CM.get(id, 20))
	var k: float = 0.65 + 0.7 * pow(r.randf(), 1.6) + 0.006 * float(skill("fish"))
	return maxi(1, int(round(base * k)))

func catch_rec(id: String) -> Dictionary:
	return s.get("catch", {}).get(id, {})

# notes a catch in Tolly's log; true when it beats a record you already held
var catches_n := 0      # since anybody last cleared it (the Derby does), and how long the last one was
var catch_cm := 0
func crop_base(k: String) -> String: return k.trim_suffix("_s").trim_suffix("_g")
func catch_note(id: String, cm: int) -> bool:
	if not FISH.has(id): return false
	catches_n += 1; catch_cm = cm
	if not s.has("catch"): s["catch"] = {}
	var r: Dictionary = s.catch.get(id, {"n": 0, "best": 0})
	var rec: bool = int(r.n) > 0 and cm > int(r.best)
	r.n = int(r.n) + 1
	r.best = maxi(int(r.best), cm)
	s.catch[id] = r
	if catch_log_full(): set_flag("catch_log_full")
	return rec

func catch_log_full() -> bool:
	return fish_caught() >= FISH.size()

func is_leg(id: String) -> bool:
	return FISH.has(id) and bool(FISH[id].get("leg", false))

func water_of(sea: bool, mill: bool) -> String:
	return "sea" if sea else ("mill" if mill else "pond")

# the legend's hunt is at its last step (bait in the bag, go and fish)
func leg_hunting(k: String) -> bool:
	var sg: Dictionary = St.stage(String(LEGENDS[k].story))
	return not sg.is_empty() and String(sg.get("key", "")) == "leg_" + k

# a hunt waiting on its sighting
func leg_sighting(k: String) -> bool:
	var sg: Dictionary = St.stage(String(LEGENDS[k].story))
	return not sg.is_empty() and String(sg.get("key", "")) == "sight_" + k

func leg_sight_now(k: String) -> bool:
	var L: Dictionary = LEGENDS[k]
	var h: float = float(s.time)
	return leg_sighting(k) and season() == int(L.se) and h >= float(L.hours[0]) and h < float(L.hours[1])

# which legend takes this bite, if any: during its hunt (with the bait) it always does; afterwards, now and then
func leg_bite(water: String, r: RandomNumberGenerator) -> String:
	for k in LEGENDS:
		var L: Dictionary = LEGENDS[k]
		if String(L.water) != water or season() != int(L.se): continue
		if leg_hunting(k) and crops_of("bait_" + k) > 0: return k
		if St.status(String(L.story)) == "done" and r.randf() < LEG_REPEAT: return k
	return ""

# a legend on the bank: the first is mounted in the house, later ones go in the bag
func pk(id: String) -> String: return String((s.get("pk", {}) as Dictionary).get(id, ""))      # what you chose (world_pick.gd)
func freed_in(water: String) -> bool: return LEGENDS.keys().any(func(k): return String(LEGENDS[k].water) == water and flag_get("freed_" + k))
func leg_landed(k: String, free: bool = false) -> String:
	var hunting: bool = leg_hunting(k)
	if hunting: inv_take("crops", "bait_" + k)
	var out: String
	if free or flag_get("freed_" + k):
		out = "It's the same one. You have a look at each other, and you put it back."
		if free: set_flag("freed_" + k); out = "Back where it lives."
	elif not flag_get("trophy_" + k):
		set_flag("trophy_" + k)
		out = "You'll have it mounted on the wall at home."
	else:
		inv_add("crops", k)
		out = "Back in the bag it goes, for the record."
	if hunting:
		var b: String = St.bump("leg_" + k)
		if b != "": out += "  " + b
	return out

func trophies() -> Array:
	var out: Array = []
	for k in LEGENDS:
		if flag_get("trophy_" + k): out.append(k)
	return out

# ---- the fish pond: one species, a fish every 3 days up to 10; at 10 it gives roe too
const FPOND_MAX := 10
const FPOND_DAYS := 3
const FPOND_ROE_MAX := 3
func fpond() -> Dictionary:
	if not s.has("fpond") or typeof(s.fpond) != TYPE_DICTIONARY: s["fpond"] = {"sp": "", "n": 0, "t": 0, "roe": 0}
	return s.fpond

func fpond_ok(id: String) -> bool:
	if not FISH.has(id): return false
	var f: Dictionary = FISH[id]
	return not bool(f.get("pot", false)) and not bool(f.get("leg", false)) and int(f.get("rd", 1)) <= 2

func roe_value(id: String) -> int:
	return 15 + int(FISH[id].sell) / 3

func fpond_stock(id: String) -> String:
	if not has_build("fishpond"): return "There's no fish pond yet. Brann can dig one."
	var p := fpond()
	if String(p.sp) != "": return "The pond already holds %s." % item_name(String(p.sp)).to_lower()
	if not fpond_ok(id): return "That won't settle in a pond."
	if not inv_take("crops", id): return "You have no %s." % item_name(id).to_lower()
	p.sp = id; p.n = 1; p.t = 0; p.roe = 0
	return "You slip the %s into the pond. Give it a few days." % item_name(id).to_lower()

# take every fish but one (the one keeps the pond breeding)
func fpond_take() -> int:
	var p := fpond()
	var n: int = maxi(0, int(p.n) - 1)
	if n > 0:
		inv_add("crops", String(p.sp), n); p.n = 1; p.t = 0
	return n

func fpond_roe() -> int:
	var p := fpond()
	var n: int = int(p.roe)
	if n > 0: inv_add("crops", "roe_" + String(p.sp), n); p.roe = 0
	return n

func fpond_empty() -> int:
	var p := fpond()
	var n: int = int(p.n)
	if String(p.sp) != "" and n > 0: inv_add("crops", String(p.sp), n)
	fpond_roe()
	p.sp = ""; p.n = 0; p.t = 0; p.roe = 0
	return n

func fpond_day(news: Array) -> void:
	if not has_build("fishpond"): return
	var p := fpond()
	if String(p.sp) == "": return
	if int(p.n) < FPOND_MAX:
		p.t = int(p.t) + 1
		if int(p.t) >= FPOND_DAYS:
			p.t = 0; p.n = int(p.n) + 1
			if int(p.n) == FPOND_MAX: news.append("The fish pond is full: ten %s. It'll give roe from tomorrow." % item_name(String(p.sp)).to_lower())
	elif int(p.roe) < FPOND_ROE_MAX:
		p.roe = int(p.roe) + 1

# ---------------------------------------------------------------- Pip's guild vault and Wick's hot spring (v0.50)
# The vault lies behind the Colossus's lair in the quarry. Restoring it is a stone-and-gold sink in
# three works, each needing the one before; the strongroom it opens adds storage, and Pip runs a
# weekly trial there for anyone who wants a fight.
const VAULT_WORKS := [
	{"id": "floor", "n": "Clear the rubble and relay the floor", "gold": 600, "stone": 60},
	{"id": "roof", "n": "Shore up the roof", "gold": 900, "stone": 80},
	{"id": "door", "n": "Rehang the strongroom door", "gold": 1500, "stone": 60},
]
const VAULT_CHEST := 60        # more storage stacks once the strongroom's open
const TRIAL_GOLD := 500        # Pip's purse for winning the week's trial

func vault_has(id: String) -> bool:
	return flag_get("vault_" + id)

func vault_works() -> int:
	var n := 0
	for w in VAULT_WORKS: if vault_has(String(w.id)): n += 1
	return n

# the next work to do, or {} when all three are done
func vault_next() -> Dictionary:
	for w in VAULT_WORKS:
		if not vault_has(String(w.id)): return w
	return {}

func vault_restoring() -> bool:
	var sg: Dictionary = St.stage("vault")
	return not sg.is_empty() and String(sg.get("key", "")) == "vault_works"

func vault_build() -> String:
	var w := vault_next()
	if w.is_empty(): return "The vault is sound."
	if not vault_restoring(): return "Pip hasn't asked you to restore it yet."
	var st: int = build_stone(int(w.stone))
	if int(s.gold) < int(w.gold) or stone() < st: return "%s: %dg and %d stone. (You have %d stone.)" % [String(w.n), int(w.gold), st, stone()]
	s.gold -= int(w.gold); stone_take(st)
	set_flag("vault_" + String(w.id))
	var b: String = St.bump("vault_works")
	return "%s: done. (%dg, %d stone)%s" % [String(w.n), int(w.gold), st, ("  " + b) if b != "" else ""]

func week() -> int:
	return (int(s.day) - 1) / 7

func trial_ready() -> bool:
	return flag_get("vault_done") and int(s.get("trial_week", -1)) != week()

# the week's trial: one of the five expedition guardians, in turn
func trial_land() -> int:
	return week() % LANDS.size()

func trial_won() -> String:
	s.trial_week = week()
	s.gold += TRIAL_GOLD
	stat_add("trials")
	return "Pip's trial won: +%dg." % TRIAL_GOLD

# Wick's hot spring in the Greenwood Glade: a bottle of warm water a day for an animal, and an evening soak
const HS_LOVE := 3
const HS_SOAK_FROM := 18.0

func hs_open() -> bool:
	return flag_get("hotspring")

func hs_bottle() -> String:
	if not hs_open(): return "The old spring is choked with stones."
	if int(s.get("hs_bottle_day", -1)) == int(s.day): return "You've filled today's bottle. The spring only spares one."
	s.hs_bottle_day = int(s.day)
	inv_add("crops", "spring_water")
	return "You fill a bottle with warm spring water. Give it to one of your animals (+%d love)." % HS_LOVE

func hs_soak() -> String:
	if not hs_open(): return "The old spring is choked with stones."
	if float(s.time) < HS_SOAK_FROM: return "Wick says the spring's for evenings. Come back after 6pm."
	if int(s.get("hs_soak_day", -1)) == int(s.day): return "You've had your soak today."
	s.hs_soak_day = int(s.day)
	s.en = float(max_en())
	s.time = float(s.time) + 1.0
	stat_add("soaks")
	return "You sink into the warm water up to your chin. An hour slips by, and you climb out with all your energy back."

# a bottle of spring water for one animal, once a day each
func hs_water_ok(a: Dictionary) -> bool:
	return crops_of("spring_water") > 0 and int(a.get("sw_day", -1)) != int(s.day)

func hs_water(a: Dictionary) -> String:
	if not hs_water_ok(a): return ""
	inv_take("crops", "spring_water")
	a.sw_day = int(s.day)
	a.love = int(a.get("love", 0)) + HS_LOVE
	return "It drinks the warm water and leans against you. (+%d love)" % HS_LOVE

# ---------------------------------------------------------------- Fenn's observatory (v0.52)
# One constellation stands highest each season. Look at it through the great telescope, after dark,
# and it goes into Fenn's catalogue. pts are on the 1280x640 night-sky view; lines join them.
const CONSTELLATIONS := [
	{"id": "c_lantern", "n": "The Lantern", "se": 0,
		"pts": [Vector2(560, 80), Vector2(620, 60), Vector2(680, 80), Vector2(690, 160), Vector2(650, 200), Vector2(590, 200), Vector2(550, 160)],
		"lines": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 0]],
		"text": "Seven stars in a ring, like a lantern held up. Sailors took their bearings from it before the harbour had a light."},
	{"id": "c_heron", "n": "The Heron", "se": 1,
		"pts": [Vector2(300, 220), Vector2(360, 150), Vector2(420, 120), Vector2(470, 90), Vector2(500, 60), Vector2(520, 110), Vector2(430, 200), Vector2(400, 260)],
		"lines": [[0, 1], [1, 2], [2, 3], [3, 4], [2, 5], [1, 6], [6, 7]],
		"text": "A long neck, one long leg, a beak aimed at the moon. It stands over the river all summer."},
	{"id": "c_wheel", "n": "The Harvest Wheel", "se": 2,
		"pts": [Vector2(900, 150), Vector2(970, 150), Vector2(935, 90), Vector2(865, 90), Vector2(830, 150), Vector2(865, 210), Vector2(935, 210)],
		"lines": [[0, 1], [0, 2], [0, 3], [0, 4], [0, 5], [0, 6], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 1]],
		"text": "Six stars round a seventh. The old farmers sowed their winter wheat when it stood upright at midnight."},
	{"id": "c_wyrm", "n": "The Sleeping Wyrm", "se": 3,
		"pts": [Vector2(150, 120), Vector2(230, 90), Vector2(320, 110), Vector2(400, 90), Vector2(470, 130), Vector2(520, 110), Vector2(580, 150), Vector2(600, 200)],
		"lines": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7]],
		"text": "A long curl of stars low in the winter sky. Fenn swears it's the same shape as the skull in the Cinder Stair."},
]

func night_now() -> bool:
	return float(s.time) >= 20.0 or float(s.time) < 4.0

func constellation_now() -> Dictionary:
	for c in CONSTELLATIONS:
		if int(c.se) == season(): return c
	return {}

func stars_seen() -> int:
	return s.get("stars", {}).size()

# look through the great telescope: records this season's constellation; true when it's new
func stargaze() -> bool:
	var c := constellation_now()
	if not s.has("stars"): s["stars"] = {}
	var fresh: bool = not s.stars.has(String(c.id))
	s.stars[String(c.id)] = int(s.day)
	St.bump("stargaze")
	if fresh and stars_seen() >= CONSTELLATIONS.size(): set_flag("star_atlas_done")
	return fresh

# ---------------------------------------------------------------- farming
func plot_key(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]

func dani_tier() -> int:
	if not s.dani: return 0
	return maxi(1, int(s.get("dani_t", 1)))

func tool_cost(base: float, tier: int) -> float:
	return base * (1.0 - 0.12 * tier)

# Check if the crop at c is part of a 3x3 grid of the same mature giant-eligible crop.
# The plot c can be at any position within the 3x3. Returns the crop name if giant crop formed, else empty string.
func check_giant_crop(c: Vector2i) -> String:
	var k := plot_key(c)
	if not s.plots.has(k): return ""
	var p: Dictionary = s.plots[k]
	var crop: String = p.crop
	if crop == "" or p.age < CROPS[crop].days: return ""
	if not CROPS[crop].get("giant", false): return ""
	# Check all 9 possible 3x3 grids that include plot c
	# The top-left of the 3x3 can be at c + Vector2i(-1,-1) through c + Vector2i(0,0)
	for gx in [-2, -1, 0]:
		for gy in [-2, -1, 0]:
			var all_mature := true
			for dx in [0, 1, 2]:
				for dy in [0, 1, 2]:
					var qc := c + Vector2i(gx + dx, gy + dy)
					var qk := plot_key(qc)
					if not s.plots.has(qk):
						all_mature = false
						break
					var qp: Dictionary = s.plots[qk]
					if qp.crop != crop or qp.age < CROPS[crop].days:
						all_mature = false
						break
				if not all_mature: break
			if all_mature: return crop
	return ""

func plot_act(c: Vector2i) -> String:
	# One contextual action per plot: till, plant, water, harvest. Returns a short message.
	var k := plot_key(c)
	var hoe: int = int(s.tools[0])
	var can: int = int(s.tools[1])
	if not s.plots.has(k):
		if not spend(tool_cost(2.0, hoe)): return "Too tired. Sleep to recover."
		s.plots[k] = {"crop": "", "age": 0, "wet": false, "fert": ""}
		return "Tilled the soil."
	var p: Dictionary = s.plots[k]
	if p.get("sp", false): return "A sprinkler waters the soil around it each night."
	if p.get("sc", false): return "A scarecrow stands guard here, scaring crows from %d plots around." % SCARE_RANGE
	if p.crop == "":
		var sel: String = s.seed_sel
		if sel == "scarecrow":
			if not inv_take("seeds", "scarecrow"): return "No scarecrows. Buy one from Marta."
			p["sc"] = true; s.flags["scarecrow_placed"] = true
			return "Placed a scarecrow. Crows keep clear of the plots around it."
		if sel == "sprinkler":
			if not inv_take("seeds", "sprinkler"): return "No sprinklers. Buy one from Marta."
			p["sp"] = true
			return "Placed a sprinkler. It waters 8 plots around it every night."
		if sel.begins_with("fert_"):
			if not FERTILIZERS.has(sel): return "Unknown fertilizer."
			if not inv_take("seeds", sel): return "Out of %s." % FERTILIZERS[sel].n
			if p.get("fert", "") != "": return "This plot already has fertilizer."
			p["fert"] = sel
			return "Applied %s." % FERTILIZERS[sel].n
		if not crop_ok(sel, k): return "%s will not grow in %s." % [sel.capitalize(), season_name()]
		if not spend(0.8): return "Too tired. Sleep to recover."
		if inv_take("seeds", sel):
			p.crop = sel; p.age = 0; p.wet = bool(int(s.wx) in [1, 2])
			return "Planted %s.%s" % [sel, "  It won't be ripe before %s is out." % season_name().to_lower() if too_late(sel) and not in_glass(k) and not (0 in CROPS[sel].se and in_vale(k)) else ""]
		return "Out of %s seeds." % sel
	if p.age >= CROPS[p.crop].days:
		if not spend(0.4): return "Too tired. Sleep to recover."
		var c0: String = p.crop
		# Check for giant crop (3x3 mature same crop)
		var giant_crop: String = check_giant_crop(c)
		if giant_crop != "":
			# Find the top-left of the 3x3 grid to clear all 9 plots
			var grid_tl: Vector2i = Vector2i(0, 0)
			var found_grid := false
			for gx in [-1, 0]:
				for gy in [-1, 0]:
					var all_mature := true
					for dx in [0, 1, 2]:
						for dy in [0, 1, 2]:
							var qc := c + Vector2i(gx + dx, gy + dy)
							var qk := plot_key(qc)
							if not s.plots.has(qk):
								all_mature = false
								break
							var qp: Dictionary = s.plots[qk]
							if qp.crop != giant_crop or qp.age < CROPS[giant_crop].days:
								all_mature = false
								break
						if not all_mature: break
					if all_mature:
						grid_tl = c + Vector2i(gx, gy)
						found_grid = true
						break
				if found_grid: break
			# Giant crop harvest: 15-21 items from 9 plots
			var r := randf()
			var count: int = 15 + int(r * 7)  # 15-21
			for i in count: inv_add("crops", giant_crop)
			s.hv = int(s.hv) + count
			xp_add("farm", 3 * count + int(CROPS[giant_crop].sell) / 4)
			var lv := farm_level()
			# fertilizer quality boost (check center plot's fertilizer)
			var center_c := grid_tl + Vector2i(1, 1)
			var center_p: Dictionary = s.plots[plot_key(center_c)]
			var fboost: float = 0.0
			if center_p.has("fert") and FERTILIZERS.has(center_p.fert):
				fboost = float(FERTILIZERS[center_p.fert].qboost)
			var qr := randf()
			var qn := ""
			# iridium: 0.5% base + 0.5% per farm level + 1.5% per watering can tier + fertilizer
			if qr < 0.005 + 0.005 * lv + 0.015 * can + fboost:
				for i in count: add_q(giant_crop, 2); qn = " (iridium quality)"
			# gold: 2% base + 1% per farm level + 3% per watering can tier + fertilizer
			elif qr < 0.02 + 0.01 * lv + 0.03 * can + fboost:
				for i in count: add_q(giant_crop, 1); qn = " (gold quality)"
			# silver: 12% base + 3% per farm level + 4% per watering can tier + fertilizer
			elif qr < 0.12 + 0.03 * lv + 0.04 * can + fboost:
				for i in count: add_q(giant_crop, 0); qn = " (silver quality)"
			# Clear all 9 plots of the grid
			for dx in [0, 1, 2]:
				for dy in [0, 1, 2]:
					var qc := grid_tl + Vector2i(dx, dy)
					var qk := plot_key(qc)
					if s.plots.has(qk):
						s.plots.erase(qk)
						s.plots[qk] = {"crop": "", "age": 0, "wet": false, "fert": ""}
			return "GIANT %s harvested! %d %s%s!" % [giant_crop.capitalize(), count, giant_crop, qn]
		# Normal harvest
		inv_add("crops", c0)
		var heir_extra := heir_bonus(c0)
		s.hv = int(s.hv) + 1
		xp_add("farm", 3 + int(CROPS[c0].sell) / 4)
		var lv := farm_level()
		# fertilizer quality boost
		var fboost: float = 0.0
		if p.has("fert") and FERTILIZERS.has(p.fert):
			fboost = float(FERTILIZERS[p.fert].qboost)
		if heir(c0): fboost += HEIR_Q
		var r := randf()
		var qn := ""
		# iridium: 0.5% base + 0.5% per farm level + 1.5% per watering can tier + fertilizer
		if r < 0.005 + 0.005 * lv + 0.015 * can + fboost:
			add_q(c0, 2); qn = " (iridium quality)"
		# gold: 2% base + 1% per farm level + 3% per watering can tier + fertilizer
		elif r < 0.02 + 0.01 * lv + 0.03 * can + fboost:
			add_q(c0, 1); qn = " (gold quality)"
		# silver: 12% base + 3% per farm level + 4% per watering can tier + fertilizer
		elif r < 0.12 + 0.03 * lv + 0.04 * can + fboost:
			add_q(c0, 0); qn = " (silver quality)"
		if CROPS[c0].get("rg", false):
			p.age = int(CROPS[c0].days / 2); p.wet = false
			return "Harvested a %s%s! It regrows.%s" % [c0, qn, heir_extra]
		s.plots.erase(k)
		s.plots[k] = {"crop": "", "age": 0, "wet": false, "fert": ""}
		return "Harvested a %s%s!%s" % [c0, qn, heir_extra]
	if not p.wet:
		if not spend(tool_cost(1.2, can)): return "Too tired. Sleep to recover."
		p.wet = true
		if can >= 2:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Variant = s.plots.get(plot_key(c + d))
				if q != null and q.crop != "" and not q.wet: q.wet = true
		return "Watered." if can < 2 else "Watered (and the plots beside it)."
	return "Already watered. Growing."

func add_q(crop: String, tier: int) -> void:
	if not s.q.has(crop): s.q[crop] = [0, 0, 0]
	s.q[crop][tier] = int(s.q[crop][tier]) + 1

func tool_upgrade_cost(i: int) -> Array:
	var t: int = int(s.tools[i])
	return [300 * (t + 1) * (t + 1), 2 * (t + 1) + 1]   # gold, ore

func house_upgrade_cost() -> int:
	return 500 if int(s.house) == 0 else 1800

# what a night's sleep is worth if you turn in now: all of it up to midnight, then a quarter less for each hour, half at 2am
func sleep_k() -> float: return clampf(1.0 - (float(s.time) - 24.0) * 0.25, 0.5, 1.0)

# Passing out costs you: a tenth of your purse for being carried home (nothing if you were home) and half your energy.
const COLLAPSE_MAX_FEE := 500
func collapse(home: bool = false) -> int:
	var fee: int = 0 if home or pk("vault") == "next" else clampi(int(s.gold) / 10, 0, COLLAPSE_MAX_FEE)
	s.gold -= fee
	s["collapsed"] = true
	new_day(false, home)
	return fee

func new_day(slept_well: bool = true, home: bool = false) -> void:
	var rest: float = sleep_k() if slept_well else 0.5
	var old_season := season()
	s.day += 1
	s.time = 6.5
	s.wx = roll_weather()
	var news: Array = []
	place_mail()
	var wet_all: bool = int(s.wx) in [1, 2]
	var dt := dani_tier()
	# sprinklers
	for k in s.plots:
		var sp: Dictionary = s.plots[k]
		if sp.get("sp", false):
			var xy: PackedStringArray = k.split(",")
			var cx := int(xy[0]); var cy := int(xy[1])
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					var q: Variant = s.plots.get("%d,%d" % [cx + dx, cy + dy])
					if q != null and q.crop != "": q.wet = true
	# retaining fertilizer keeps soil watered overnight
	for k in s.plots:
		var p: Dictionary = s.plots[k]
		if p.get("fert", "") == "fert_retain" and p.crop != "":
			p.wet = true
	for k in s.plots:
		var p: Dictionary = s.plots[k]
		if p.get("sp", false): continue
		if p.crop != "" and (p.wet or dt >= 1 or wet_all) and p.age < CROPS[p.crop].days and int(s.wx) != 3:
			p.age += 1
		p.wet = false
	pot_night()
	crow_raid(news)
	if is_jon() and flag_get("dani_home"): news.append("Dani left breakfast on the table.")
	# season change: out-of-season crops wither
	if season() != old_season:
		var w := 0
		for k in s.plots:
			var p: Dictionary = s.plots[k]
			if p.crop != "" and not crop_ok(p.crop, k):
				p.crop = ""; p.age = 0; w += 1
		news.append("A new season: %s." % season_name() + (" %d crops withered." % w if w > 0 else ""))
	# Dani's work
	if dt >= 1:
		var wage: int = int(DANI_TIERS[dt - 1].wage)
		if int(s.gold) >= wage:
			s.gold -= wage
			if dt >= 2:
				var n := 0
				for k in s.plots:
					var p: Dictionary = s.plots[k]
					if p.crop != "" and p.age >= CROPS[p.crop].days:
						inv_add("crops", p.crop); n += 1
						if CROPS[p.crop].get("rg", false): p.age = int(CROPS[p.crop].days / 2)
						else: p.crop = ""; p.age = 0
				if n > 0: news.append("Dani harvested %d crops." % n)
			if dt >= 3:
				var m := 0
				for k in s.plots:
					var p: Dictionary = s.plots[k]
					if p.get("sp", false) or p.crop != "": continue
					for c in SEL_ORDER:
						if CROPS.has(c) and int(s.seeds.get(c, 0)) > 0 and crop_ok(c, k):
							inv_take("seeds", c); p.crop = c; p.age = 0; m += 1
							break
				if m > 0: news.append("Dani planted %d rows." % m)
		else:
			news.append("Dani couldn't be paid (%dg) and stayed home." % wage)
	# artisan machines
	for d in s.decor:
		if MACHINES.has(d.k) and String(d.get("in", "")) != "" and int(d.get("days", 0)) > 0:
			d.days = int(d.days) - 1
			if int(d.days) == 0: news.append("Your %s is ready." % MACHINES[d.k].n.to_lower())
	# shipping bin pays at dawn: keep an itemised summary for the morning screen
	s.summary = {"day": int(s.day) - 1, "ship": s.get("shipped", {}).duplicate(), "total": int(s.bin)}
	s.shipped = {}
	if int(s.bin) > 0:
		s.gold += int(s.bin); news.append("The shipping bin paid %dg." % int(s.bin)); s.bin = 0
	# the herd went out to Thistledown yesterday: grass instead of hay, and a happier evening
	var grazed: bool = int(s.get("graze", -1)) == int(s.day) - 1
	if grazed: news.append("The herd came back from Thistledown Pasture fat and content.")
	var brought: Dictionary = {}
	for ai in s.herd.size():
		var a: Dictionary = s.herd[ai]
		if grazed and not a.get("yg", false):
			if not a.fed: a.fed = true; a.love = int(a.get("love", 0)) + 1
			a.love = int(a.get("love", 0)) + 1
		if a.get("yg", false):
			a.age = int(a.get("age", 0)) + 1
			if a.age >= 3: a.yg = false; news.append("A young %s grew up." % a.k)
		elif a.fed and String(ANIMALS[a.k].prod) != "":
			a.ready = true
			# a day at grass is a day off: what they made comes home in the shed basket, no rounds to walk
			if grazed:
				var gp: String = collect_animal(ai)
				if gp != "": brought[item_name(gp)] = int(brought.get(item_name(gp), 0)) + 1
		a.fed = false; a.pet = false
	if not brought.is_empty():
		var bl: Array = []
		for bk in brought: bl.append("%d %s" % [brought[bk], String(bk).to_lower()])
		news.append("The herd brought home: %s. It's in your bag." % ", ".join(bl))
	dog_collect(news)
	fpond_day(news)
	stud_mark()
	var sf: int = silo_dawn_feed()
	if sf > 0: news.append("The silo filled the troughs at dawn: %d animal%s fed." % [sf, "" if sf == 1 else "s"])
	pet_day(news)
	if not ev_today().is_empty(): news.append("%s today: %s." % [ev_today().n, ev_today().where])
	if fest_key() != "": news.append("Today is the %s! %s." % [FEST[fest_key()].n, {"plant": "Everybody's in the Square, from 9am till 8pm", "derby": "Everybody's at Pond Green, from 9am till 8pm", "harvest": "Bring three things to the Square, 9am till 8pm", "lantern": "Be in the Square after 6pm"}[fest_key()]])
	if day_of_season() == SEASON_DAYS and doomed() > 0: news.append("The last day of %s. %d of your crops won't see %s: pick what's ripe." % [season_name().to_lower(), doomed(), String(SEASONS[(season() + 1) % 4]).to_lower()])
	St.day_tick(news)
	s.talked = {}; s.gifted = {}; s.gave = {}
	s.en = clampf(float(max_en()) * rest, minf(float(s.en), float(max_en())), float(max_en()))      # a short night never leaves you with less than you went to bed with
	if slept_well and rest < 0.98: news.append("A late night. You wake up with %d%% of your energy." % int(round(rest * 100.0)))
	if not slept_well and home: news.append("You nodded off where you stood. You wake up tired.")
	elif not slept_well:
		news.append("You were found asleep in the open and carried home. You wake up tired, and lighter in the purse.")
	s["news"] = news
	s.summary["news"] = news
	day_mail()
	save()

func sell_crops() -> int:
	var mult: float = 1.2 * (1.25 if is_fair() else 1.0)
	if not s.has("shipped"): s.shipped = {}
	var g := int(crop_worth() * mult); var fsp: Dictionary = fish_split(); var nf := 0
	for k in s.crops:
		var n: int = int(s.crops[k])
		if n <= 0: continue
		var one := {k: n}
		var keep: Dictionary = s.crops
		s.crops = one
		var w := int(float(fsp[k]) * mult) if fsp.has(k) else int(crop_worth() * mult)
		s.crops = keep
		if fsp.has(k): nf += n
		var cur: Array = s.shipped.get(k, [0, 0])
		s.shipped[k] = [int(cur[0]) + n, int(cur[1]) + w]
	if nf > 0: s["fish_sold"] = fish_sold_today() + nf; s["fish_sday"] = int(s.day)
	s.crops = {}
	s.q = {}
	s.bin = int(s.bin) + g
	return g

# Brann pays full price for the first 10 ore a day, half for the next 10, then a token 5g. A bar counts as
# the 3 ore it was smelted from, so the forge is no way round the curve. (v0.45: the quarry alone was
# out-earning a year of farming nearly two to one.)
const ORE_CURVE := [[10, 30], [10, 15], [1000000, 5]]
const BAR_ORE := 3
const BAR_PRICE := 70

func ore_sold_today() -> int:
	return int(s.get("ore_sold", 0)) if int(s.get("ore_day", -1)) == int(s.day) else 0

# what n more ore would fetch today, starting from `from` already sold
func ore_value(n: int, from: int = -1) -> int:
	var at: int = ore_sold_today() if from < 0 else from
	var g := 0
	for k in n:
		var x: int = at + k
		var edge := 0
		for step in ORE_CURVE:
			edge += int(step[0])
			if x < edge: g += int(step[1]); break
	return g

func ore_mark(n: int) -> void:
	if int(s.get("ore_day", -1)) != int(s.day): s.ore_day = int(s.day); s.ore_sold = 0
	s.ore_sold = int(s.ore_sold) + n

# a bar's price today: 70g while the ore it stands for would still fetch full price, less as the curve drops
func bar_value(nb: int) -> int:
	var g := 0
	var at: int = ore_sold_today()
	for b in nb:
		g += int(round(float(BAR_PRICE) * float(ore_value(BAR_ORE, at + b * BAR_ORE)) / float(BAR_ORE * 30)))
	return g

func sell_bars() -> int:
	var nb := int(s.get("bars", 0))
	var gb := bar_value(nb)
	ore_mark(nb * BAR_ORE)
	s.bars = 0
	s.gold += gb
	return gb

func sell_ore() -> int:
	var n := int(s.ore)
	var g := ore_value(n)
	ore_mark(n)
	s.ore = 0
	s.gold += g
	return g

# ---- stone (v0.45): the building material. A counter like ore, never sold.
const STONE_PRICE := 5

func stone() -> int:
	return int(s.get("stone", 0))

func stone_add(n: int) -> void:
	s.stone = stone() + n
	if n > 0: stat_add("stone", n)

func stone_take(n: int) -> bool:
	if stone() < n: return false
	s.stone = stone() - n
	return true

func stone_buy(n: int) -> String:
	var c: int = n * STONE_PRICE
	if int(s.gold) < c: return "%d stone costs %dg." % [n, c]
	s.gold -= c; stone_add(n)
	return "Brann's lads bring round %d stone. (%d in the yard)" % [n, stone()]

# what placing a piece costs, paid in whatever it's paid in
func place_cost_text(info: Dictionary) -> String:
	if int(info.get("stone", 0)) > 0: return "%d stone" % int(info.stone)
	return "%dg" % int(info.get("cost", 0))

func decor_known(k: String) -> bool: return not DECOR[k].has("need") or flag_get(String(DECOR[k].need))

func can_place(info: Dictionary) -> bool:
	if int(info.get("stone", 0)) > 0: return stone() >= int(info.stone)
	return int(s.gold) >= int(info.get("cost", 0))

func pay_place(info: Dictionary) -> bool:
	if not can_place(info): return false
	if int(info.get("stone", 0)) > 0: return stone_take(int(info.stone))
	s.gold -= int(info.get("cost", 0)); return true

# taking a piece up: half its gold back, or all of its stone
func refund_place(info: Dictionary) -> void:
	if int(info.get("stone", 0)) > 0: stone_add(int(info.stone))
	else: s.gold += int(info.get("cost", 0)) / 2

# ---------------------------------------------------------------- fights
func start_fight(mode: String, floor_n: int) -> void:
	fight = {"mode": mode, "floor": floor_n}
	fight_result = {}

# ---- the Descent's lift and its daily pickings (v0.59)
# the lift at Delvers' Landing stops below every guardian you have beaten: floors 6, 11, 16... and the top
func lift_stops() -> Array:
	var out: Array = []
	if int(s.descent_best) < 5: return out
	out.append(1)
	for k in range(1, int(s.descent_best) / 5 + 1): out.append(k * 5 + 1)
	return out

# a floor's sacks, pots and chests refill overnight, so running one floor over and over pays its clear only
func descent_mark(fl: int) -> void:
	if int(s.get("picked_day", -1)) != int(s.day): s["picked_day"] = int(s.day); s["picked"] = []
	if not (s.picked as Array).any(func(x): return int(x) == fl): s.picked.append(fl)

func descent_picked(fl: int) -> bool:
	return int(s.get("picked_day", -1)) == int(s.day) and (s.get("picked", []) as Array).any(func(x): return int(x) == fl)

func finish_fight(won: bool, kills: int, ore: int) -> String:
	var mode: String = fight.get("mode", "")
	var fl: int = fight.get("floor", 1)
	var out := ""
	if mode == "land":
		var L: Dictionary = LANDS[clampi(fl, 0, LANDS.size() - 1)]
		if won:
			var first2: bool = not flag_get("land_" + L.id)
			s.gold += L.gold if first2 else L.gold / 4
			if first2:
				set_flag("land_" + L.id)
				s.flags["item_" + L.id] = true
			out = "%s falls. +%dg%s" % [L.boss, L.gold if first2 else L.gold / 4, ". You take the %s." % L.item if first2 else "."]
			if bool(fight.get("trial", false)): out += "  " + trial_won()
			for sl in St.refresh(): out += "\n" + String(sl)
		else:
			var lost2 := int(int(s.gold) * 0.1); s.gold -= lost2
			out = "The %s drove you back. Lost %dg." % [L.n, lost2]
		fight = {}
		save()
		return out
	var gm: float = (1.25 if int(s.get("totem", 0)) == 0 and not fight.get("toff", false) else 1.0) * (1.5 if fight.get("mod", "") == "bounty" else 1.0)
	if kills > 0: xp_add("combat", kills * 4)
	if won:
		if mode == "mine":
			var cl: int = int(fight.get("cleared", fl))
			var legacy: bool = not fight.has("cleared")
			s.mine_best = max(int(s.mine_best), cl if not legacy else fl)
			if legacy: ore = maxi(ore, 1 + fl / 3)
			if randf() < 0.08 * skill("mine"): ore += 1
			if bool(s.get("lantern", false)): ore += 1
			xp_add("mine", 5 + ore * 3)
			s.ore += ore
			var floors: int = 1 if legacy else maxi(0, cl - int(fight.get("start", fl)) + 1)
			var g := 0
			for fi in floors: g += int((10 + (int(fight.get("start", fl)) + fi) * 4) * gm)
			if legacy: g = int((10 + fl * 4) * gm)
			g += int(fight.get("gold", 0))
			s.gold += g
			for it in fight.get("items", []): inv_add("crops", it)
			s.delve_best = maxi(int(s.get("delve_best", 0)), cl)
			out = "Back up the ladder. Floors cleared %d, +%d ore, +%dg%s." % [floors, ore, g, (", " + str(fight.get("items", []).size()) + " finds") if fight.get("items", []).size() > 0 else ""]
		elif mode == "descent":
			var first: bool = fl > int(s.descent_best)
			s.descent_best = max(int(s.descent_best), fl)
			stat_add("floors")
			var vow_t: String = vow_settle(fl)
			# v0.59: what you pick up down there is paid out too (v0.58 showed it and then dropped it)
			var g2 := int((15 + fl * 8) * gm) + int(fight.get("gold", 0))
			s.gold += g2; s.ore += ore
			var its: Array = fight.get("items", [])
			for it2 in its: inv_add("crops", it2)
			descent_mark(fl)
			out = "Descent floor %d cleared. +%dg%s%s." % [fl, g2, ", +%d ore" % ore if ore > 0 else "", ", %d find%s" % [its.size(), "" if its.size() == 1 else "s"] if not its.is_empty() else ""]
			if fl % 5 == 0 and first:
				s.bosses = mini(8, max(int(s.bosses), fl / 5))
				out += " A guardian has fallen. The lift stops at floor %d now." % (fl + 1)
			if fl % 5 == 0:
				var crng := RandomNumberGenerator.new(); crng.randomize()
				var gc: String = Cl.guardian_card(crng)
				if gc != "": out += " It was carrying a card: %s." % Cl.card_line(gc)
			out += vow_t
		elif mode == "arena":
			var g3: int = int(fight.get("gold", 0)) + 150
			s.gold += g3
			s.arena_best = max(int(s.get("arena_best", 0)), 10)
			out = "You held all ten waves of the Arena! +%dg." % g3
	else:
		var lost := int(int(s.gold) * 0.1)
		s.gold -= lost
		out = "You were carried back to the village. Lost %dg." % lost
		if mode == "mine":
			var keep := ore / 2
			s.ore += keep; s.mine_best = max(int(s.mine_best), int(fight.get("cleared", 0)))
			out += " You kept %d ore." % keep
		elif mode == "descent" and ore > 0:
			s.ore += ore / 2
			out += " You kept %d ore." % (ore / 2)
		elif mode == "arena":
			var held: int = maxi(0, int(fight.get("wave", 1)) - 1)
			s.arena_best = max(int(s.get("arena_best", 0)), held)
			out += " The arena's gold went with you. You held %d wave%s." % [held, "" if held == 1 else "s"]
	fight = {}
	save()
	return out


# ---------------------------------------------------------------- Stardew-style layer: skills, foraging, artisan machines, mail, day summary
const SKILLS := ["farm", "forage", "fish", "mine", "combat"]
const SKILL_N := {"farm": "Farming", "forage": "Foraging", "fish": "Fishing", "mine": "Mining", "combat": "Combat"}
const SKILL_PERK := {"farm": "Better crop quality, tilling and watering cost less energy", "forage": "Chance of double finds, berry bushes give more",
	"fish": "Wider catch zone", "mine": "Chance of extra ore", "combat": "+1 health every 3 levels"}
# the sprite a forage item wears while it is still growing in the world
func forage_node(k: String) -> String:
	if not FORAGE.has(k): return ""
	var d: Dictionary = FORAGE[k]
	return String(d.node) if d.has("node") else String(d.icon)

const FORAGE := {
	# "node" is the prop that sits in the grass; "icon" is the thing in your bag. Where they differ, the
	# node is a plant you can read from across a clearing and the icon is the picked item.
	"leek": {"n": "Wild leek", "sell": 30, "en": 14, "se": [0], "icon": "g_m_herb", "node": "g_n_herb"}, "dandelion": {"n": "Dandelion", "sell": 22, "en": 8, "se": [0], "icon": "tf_flower"},
	"spiceberry": {"n": "Spice berry", "sell": 40, "en": 12, "se": [1], "icon": "tf_spice", "node": "g_n_berry2"}, "sweetpea": {"n": "Sweet pea", "sell": 35, "en": 6, "se": [1], "icon": "tf_flower", "node": "g_n_fibre0"},
	"mushroom": {"n": "Wild mushroom", "sell": 45, "en": 16, "se": [2], "icon": "g_m_mushroom", "node": "g_n_mush0"}, "hazelnut": {"n": "Hazelnut", "sell": 50, "en": 10, "se": [2], "icon": "tf_nut", "node": "g_n_fibre2"},
	"holly": {"n": "Holly", "sell": 40, "en": 6, "se": [3], "icon": "tf_holly"}, "winterroot": {"n": "Winter root", "sell": 55, "en": 18, "se": [3], "icon": "tf_root"},
	"berry": {"n": "Wild berries", "sell": 18, "en": 10, "se": [0, 1, 2], "icon": "g_m_berry", "node": "g_n_berry1"},
	# the Hollow Fen, south of the stair: wet ground, standing water, things that like both
	"reedmace": {"n": "Reedmace", "sell": 34, "en": 8, "se": [0, 1, 2, 3], "icon": "g_m_reed", "node": "g_n_reed"},
	"bogbean": {"n": "Bogbean", "sell": 62, "en": 20, "se": [0, 1], "icon": "tf_flower", "node": "g_n_fibre0"},
	"marshcap": {"n": "Marsh cap", "sell": 78, "en": 24, "se": [2, 3], "icon": "g_m_mushroom", "node": "g_n_mush1"},
	"fenglass": {"n": "Fen glasswort", "sell": 48, "en": 12, "se": [1, 2], "icon": "g_m_fibre", "node": "g_n_herb"},
	# Tidal Cove's beach (v0.61): two shells a season, and what the sea throws up. "beach" keeps them off the farm
	"cockle": {"n": "Cockle shell", "sell": 18, "en": 0, "se": [0], "icon": "cv_cockle", "beach": true}, "periwinkle": {"n": "Periwinkle", "sell": 26, "en": 0, "se": [0], "icon": "cv_periwinkle", "beach": true},
	"scallop": {"n": "Scallop shell", "sell": 34, "en": 0, "se": [1], "icon": "cv_scallop", "beach": true}, "topshell": {"n": "Painted topshell", "sell": 30, "en": 0, "se": [1], "icon": "cv_topshell", "beach": true},
	"razorshell": {"n": "Razor shell", "sell": 20, "en": 0, "se": [2], "icon": "cv_razorshell", "beach": true}, "cowrie": {"n": "Cowrie", "sell": 42, "en": 0, "se": [2], "icon": "cv_cowrie", "beach": true},
	"sanddollar": {"n": "Sand dollar", "sell": 30, "en": 0, "se": [3], "icon": "cv_sanddollar", "beach": true}, "wentletrap": {"n": "Wentletrap", "sell": 48, "en": 0, "se": [3], "icon": "cv_wentletrap", "beach": true},
	"driftwood": {"n": "Driftwood", "sell": 12, "en": 0, "se": [0, 1, 2, 3], "icon": "cv_drift2", "beach": true}, "coconut": {"n": "Coconut", "sell": 26, "en": 18, "se": [0, 1, 2, 3], "icon": "cv_coconut", "beach": true},
	# Highland Ridge and Sunken Hollow (v1.1): "beach" again, so they only grow where they grow
	"snowbell": {"n": "Snowbell", "sell": 28, "en": 8, "se": [0, 3], "icon": "hr_snowbell", "beach": true}, "cloudberry": {"n": "Cloudberries", "sell": 30, "en": 20, "se": [1, 2], "icon": "hr_cloudberry", "beach": true},
	"frostmoss": {"n": "Frost moss", "sell": 18, "en": 6, "se": [0, 1, 2, 3], "icon": "hr_frostmoss", "beach": true}, "skyfeather": {"n": "Eagle feather", "sell": 24, "en": 0, "se": [0, 1, 2, 3], "icon": "hr_feather", "beach": true},
	"moonlily": {"n": "Moon lily", "sell": 32, "en": 8, "se": [0, 1], "icon": "sh_moonlily", "beach": true}, "lanterncap": {"n": "Lantern cap", "sell": 34, "en": 18, "se": [2, 3], "icon": "sh_glowcap", "beach": true},
	"watercress": {"n": "Watercress", "sell": 16, "en": 14, "se": [0, 1, 2, 3], "icon": "sh_cress", "beach": true}, "votive": {"n": "Votive coin", "sell": 22, "en": 0, "se": [0, 1, 2, 3], "icon": "sh_votive", "beach": true},
	"skysilver": {"n": "Skysilver", "sell": 12, "en": 0, "se": [], "icon": "hr_skysilver", "beach": true}, "lampglass": {"n": "Lampglass", "sell": 12, "en": 0, "se": [], "icon": "sh_lampglass", "beach": true},
	# the Amber Waste (v1.6)
	"date": {"n": "Dates", "sell": 24, "en": 18, "se": [0, 1, 2, 3], "icon": "wa_date", "beach": true}, "pricklypear": {"n": "Prickly pear", "sell": 34, "en": 16, "se": [1, 2], "icon": "wa_pear", "beach": true},
	"sandrose": {"n": "Sand rose", "sell": 30, "en": 0, "se": [0, 3], "icon": "wa_rose", "beach": true}, "aloe": {"n": "Aloe", "sell": 22, "en": 10, "se": [0, 1, 2, 3], "icon": "wa_aloe", "beach": true},
	"sunglass": {"n": "Sunglass", "sell": 6, "en": 0, "se": [], "icon": "wa_sunglass", "beach": true},
	"palecap": {"n": "Palecap", "sell": 8, "en": 12, "se": [], "icon": "uw_i_pale", "beach": true}, "velvetfoot": {"n": "Velvetfoot", "sell": 12, "en": 16, "se": [], "icon": "uw_i_velvet", "beach": true},
	"inkhorn": {"n": "Inkhorn", "sell": 16, "en": 8, "se": [], "icon": "uw_i_ink", "beach": true}, "moonhood": {"n": "Moonhood", "sell": 45, "en": 60, "se": [], "icon": "uw_i_moon", "beach": true},
	"bluestone": {"n": "Bluestone", "sell": 6, "en": 0, "se": [], "icon": "og_bluestone", "beach": true},
	# the Old Orchard, gone wild behind the farm
	"crabapple": {"n": "Crab apple", "sell": 28, "en": 12, "se": [2, 3], "icon": "g_m_berry", "node": "g_n_berry1"},
	"quince": {"n": "Quince", "sell": 85, "en": 22, "se": [2], "icon": "g_i_turnip", "node": "g_n_fibre2"},
	"orchardmint": {"n": "Orchard mint", "sell": 38, "en": 10, "se": [0, 1, 2], "icon": "g_m_herb", "node": "g_n_herb"},
	"bramblehoney": {"n": "Wild comb", "sell": 110, "en": 30, "se": [1, 2], "icon": "g_m_sap", "node": "g_n_berry2"},
	"bf_cabbage": {"n": "Cabbage white", "sell": 35, "en": 0, "se": [], "icon": "bfi_cabbage"}, "bf_monarch": {"n": "Monarch butterfly", "sell": 60, "en": 0, "se": [], "icon": "bfi_monarch"},
	"bf_azure": {"n": "Azure butterfly", "sell": 75, "en": 0, "se": [], "icon": "bfi_azure"}, "bf_admiral": {"n": "Red admiral", "sell": 70, "en": 0, "se": [], "icon": "bfi_admiral"},
	"bf_morpho": {"n": "Blue morpho", "sell": 140, "en": 0, "se": [], "icon": "bfi_morpho"}, "bf_luna": {"n": "Luna moth", "sell": 120, "en": 0, "se": [], "icon": "bfi_luna"},
}
const MACHINES := {"jar": {"n": "Preserves jar", "cost": 150, "ore": 1, "days": 1, "art": "fu_jarsh", "sc": 0.9, "pre": "jam_", "word": "jam"},
	"keg": {"n": "Keg", "cost": 300, "ore": 2, "days": 2, "art": "fu_barrel", "sc": 1.6, "pre": "juice_", "word": "juice"},
	"mill": {"n": "Mill", "cost": 500, "ore": 3, "days": 1, "art": "tf_mill", "sc": 0.9, "pre": "flour_", "word": "flour"},
	"loom": {"n": "Loom", "cost": 450, "ore": 2, "days": 2, "art": "cr_wb1", "sc": 1.6, "pre": "cloth_", "word": "cloth", "ins": ["wool"]},
	"press": {"n": "Cheese press", "cost": 400, "ore": 2, "days": 2, "art": "g_d_bench", "sc": 1.8, "pre": "cheese_", "word": "cheese", "ins": ["milk", "goat_milk"]},
	"seedmaker": {"n": "Seed Maker", "cost": 250, "ore": 2, "days": 1, "art": "g_d_bench", "sc": 1.2, "pre": "seed_", "word": "seeds", "seed": true}}

func machine_accepts(m: Dictionary, id: String) -> bool:
	if String(m.get("pre", "")) == "jam_" and id.begins_with("roe_"): return true   # the jar ages roe
	if m.has("ins"): return id in m.ins
	if m.get("seed", false): return CROPS.has(id)  # Seed Maker accepts any crop
	return CROPS.has(id)
const EAT := {"egg": 20, "duck_egg": 25, "milk": 25, "goat_milk": 30, "cream": 35, "truffle": 30, "ostrich_egg": 40, "honey": 35}


# ---- professions: at skill level 5 pick one of two, at level 10 pick one of two that grow from it
const PROFS := {
	"harvester": {"sk": "farm", "t": 5, "n": "Harvester", "d": "Crops sell for 10% more", "fx": {"sell_crop": 0.10}},
	"tiller": {"sk": "farm", "t": 5, "n": "Tiller", "d": "Farm work costs 15% less energy", "fx": {"en_cost": 0.15}},
	"tycoon": {"sk": "farm", "t": 10, "from": "harvester", "n": "Tycoon", "d": "Crops sell for another 20% more", "fx": {"sell_crop": 0.20}},
	"artisan": {"sk": "farm", "t": 10, "from": "harvester", "n": "Artisan", "d": "Jam, juice, flour, cloth and cheese sell for 30% more", "fx": {"sell_art": 0.30}},
	"stalwart": {"sk": "farm", "t": 10, "from": "tiller", "n": "Stalwart", "d": "+40 maximum energy", "fx": {"max_en": 40}},
	"tireless": {"sk": "farm", "t": 10, "from": "tiller", "n": "Tireless", "d": "Farm work costs a further 25% less energy", "fx": {"en_cost": 0.25}},
	"gatherer": {"sk": "forage", "t": 5, "n": "Gatherer", "d": "20% chance of a double find", "fx": {"dbl": 0.20}},
	"botanist": {"sk": "forage", "t": 5, "n": "Botanist", "d": "Forage sells for 25% more", "fx": {"sell_forage": 0.25}},
	"lucky": {"sk": "forage", "t": 10, "from": "gatherer", "n": "Lucky", "d": "A further 25% chance of a double find", "fx": {"dbl": 0.25}},
	"trapper": {"sk": "forage", "t": 10, "from": "gatherer", "n": "Forager's friend", "d": "Forage sells for 20% more", "fx": {"sell_forage": 0.20}},
	"herbalist": {"sk": "forage", "t": 10, "from": "botanist", "n": "Herbalist", "d": "Forage sells for another 40% more", "fx": {"sell_forage": 0.40}},
	"naturalist": {"sk": "forage", "t": 10, "from": "botanist", "n": "Naturalist", "d": "A 20% chance of a double find", "fx": {"dbl": 0.20}},
	"angler": {"sk": "fish", "t": 5, "n": "Angler", "d": "Fish sell for 15% more", "fx": {"sell_fish": 0.15}},
	"mariner": {"sk": "fish", "t": 5, "n": "Mariner", "d": "A much wider catch zone", "fx": {"zone": 0.06}},
	"fisher": {"sk": "fish", "t": 10, "from": "angler", "n": "Fisher", "d": "Fish sell for another 25% more", "fx": {"sell_fish": 0.25}},
	"trawler": {"sk": "fish", "t": 10, "from": "angler", "n": "Trawler", "d": "A wider catch zone and 10% more for fish", "fx": {"zone": 0.04, "sell_fish": 0.10}},
	"pilot": {"sk": "fish", "t": 10, "from": "mariner", "n": "Pilot", "d": "An even wider catch zone", "fx": {"zone": 0.06}},
	"sailor": {"sk": "fish", "t": 10, "from": "mariner", "n": "Sailor", "d": "Wide catch zone and 20% more for fish", "fx": {"zone": 0.03, "sell_fish": 0.20}},
	"miner": {"sk": "mine", "t": 5, "n": "Miner", "d": "Extra ore from every rock", "fx": {"ore": 1}},
	"geologist": {"sk": "mine", "t": 5, "n": "Geologist", "d": "Rocks break in fewer hits (+30% mining damage)", "fx": {"rock": 0.30}},
	"blacksmith": {"sk": "mine", "t": 10, "from": "miner", "n": "Blacksmith", "d": "Two extra ore from every rock", "fx": {"ore": 1}},
	"prospector": {"sk": "mine", "t": 10, "from": "miner", "n": "Prospector", "d": "Extra ore and rocks break 30% faster", "fx": {"ore": 1, "rock": 0.30}},
	"excavator": {"sk": "mine", "t": 10, "from": "geologist", "n": "Excavator", "d": "Rocks break 60% faster", "fx": {"rock": 0.60}},
	"gemcutter": {"sk": "mine", "t": 10, "from": "geologist", "n": "Gem cutter", "d": "An extra ore from every rock", "fx": {"ore": 1}},
	"fighter": {"sk": "combat", "t": 5, "n": "Fighter", "d": "+15% weapon damage", "fx": {"dmg": 0.15}},
	"guardian": {"sk": "combat", "t": 5, "n": "Guardian", "d": "+3 maximum health", "fx": {"hp": 3}},
	"champion": {"sk": "combat", "t": 10, "from": "fighter", "n": "Champion", "d": "+25% weapon damage", "fx": {"dmg": 0.25}},
	"brute": {"sk": "combat", "t": 10, "from": "fighter", "n": "Brute", "d": "+15% damage and +2 health", "fx": {"dmg": 0.15, "hp": 2}},
	"defender": {"sk": "combat", "t": 10, "from": "guardian", "n": "Defender", "d": "+5 maximum health", "fx": {"hp": 5}},
	"paladin": {"sk": "combat", "t": 10, "from": "guardian", "n": "Paladin", "d": "+3 health and +10% damage", "fx": {"hp": 3, "dmg": 0.10}},
}

func prof_have(id: String) -> bool:
	for k in s.get("prof", {}):
		if id in s.prof[k]: return true
	return false

func pstat(stat: String) -> float:
	var t: float = home_stat(stat)
	for k in s.get("prof", {}):
		for id in s.prof[k]:
			t += float(PROFS[id].fx.get(stat, 0.0))
	return t

# the professions a skill is waiting for the player to choose between (empty if none due)
func prof_choices(k: String) -> Array:
	var have: Array = s.get("prof", {}).get(k, [])
	var tier := 5 if have.size() == 0 else 10
	if have.size() >= 2 or skill(k) < tier: return []
	var out: Array = []
	for id in PROFS:
		var p: Dictionary = PROFS[id]
		if p.sk == k and p.t == tier and (tier == 5 or p.from == have[0]): out.append(id)
	return out

func prof_due() -> String:
	for k in SKILLS:
		if not prof_choices(k).is_empty(): return k
	return ""

func prof_choose(k: String, id: String) -> void:
	if not s.has("prof"): s.prof = {}
	if not s.prof.has(k): s.prof[k] = []
	if id in prof_choices(k): s.prof[k].append(id)
	save()

func prof_names(k: String) -> String:
	var a: Array = []
	for id in s.get("prof", {}).get(k, []): a.append(PROFS[id].n)
	return ", ".join(a)

func skill(k: String) -> int:
	var x: int = int(s.get("xp", {}).get(k, 0))
	var l := 0
	while l < 10 and x >= 30 * (l + 1) * (l + 1) + 20 * (l + 1): l += 1
	return l

func skill_next(k: String) -> Array:
	var l := skill(k)
	var lo: int = 0 if l == 0 else 30 * l * l + 20 * l
	var hi: int = 30 * (l + 1) * (l + 1) + 20 * (l + 1)
	return [int(s.get("xp", {}).get(k, 0)) - lo, hi - lo]

func xp_add(k: String, n: int) -> void:
	if not s.has("xp"): s.xp = {}
	var before := skill(k)
	s.xp[k] = int(s.xp.get(k, 0)) + n
	var after := skill(k)
	if after > before: Sfx.play("levelup"); msgs.append("%s level %d! %s." % [SKILL_N[k], after, SKILL_PERK[k]])

# a seed, fertilizer or placeable by its proper name rather than its id
func seed_name(id: String) -> String:
	if FERTILIZERS.has(id): return String(FERTILIZERS[id].n)
	if id == "scarecrow": return "Scarecrow"
	if id == "sprinkler": return "Sprinkler"
	if id == "crab_pot": return "Crab pot"
	if CROPS.has(id): return "%s seeds" % String(id).capitalize()
	return String(id).capitalize()

func item_name(id: String) -> String:
	if HONEYS.has(id): return String(HONEYS[id].n)
	if FISH.has(id) and FISH[id].has("n"): return String(FISH[id].n)
	if BAIT.has(id): return String(BAIT[id])
	if id == "spring_water": return "Spring water"
	if id.begins_with("aged_roe_") and FISH.has(id.substr(9)): return "Aged %s roe" % item_name(id.substr(9)).to_lower()
	if id.begins_with("roe_") and FISH.has(id.substr(4)): return "%s roe" % item_name(id.substr(4))
	if id.begins_with("dish_") and DISHES.has(id.substr(5)): return String(DISHES[id.substr(5)].n)
	if FORAGE.has(id): return FORAGE[id].n
	for m in MACHINES.values():
		if id.begins_with(m.pre): return "%s %s" % [id.substr(String(m.pre).length()).replace("_", " ").capitalize(), m.word]
	if id.ends_with("_s"): return id.substr(0, id.length() - 2).capitalize() + " (silver)"
	if id.ends_with("_g"): return id.substr(0, id.length() - 2).capitalize() + " (gold)"
	return id.replace("_", " ").capitalize()

func eat_value(id: String) -> int:
	if id.begins_with("dish_") and DISHES.has(id.substr(5)): return int(DISHES[id.substr(5)].en)
	if FORAGE.has(id): return int(FORAGE[id].en)
	if CROPS.has(id): return int(CROPS[id].sell) / 2 + 6
	if EAT.has(id): return int(EAT[id])
	if FISH.has(id): return 10 + int(FISH[id].sell) / 10
	if id.begins_with("jam_") or id.begins_with("juice_"): return 40
	return 0

# ---- things said once (v5.0). The world's are TIPS in world_core.gd
func tip_done(id: String) -> void:
	if not s.has("tips"): s["tips"] = {}
	s.tips[id] = true
# how to fight, said the first time there's something to fight, in the wilds or the Descent, a step at a time: each goes when you've done it
const LESSON := [["Hit it", "{attack} swings your sword. Three in a row, and the third hits twice as hard."],
	["Get out of the way", "It goes red when it's about to swing. {roll} rolls you clear, and nothing can touch you while you're rolling."],
	["Or don't", "Hold {block} to guard what's in front of you. Raise it just as the blow lands and it's stunned instead of you."]]
func lesson() -> int:      # the step you're on (-1: you know all this)
	var n: int = int(s.get("tips", {}).get("fight", 0))
	return -1 if n >= LESSON.size() or int(s.descent_best) > 0 or int(s.mine_best) > 0 else n
func lesson_did(i: int) -> void:      # -1: put it away
	if not s.has("tips"): s["tips"] = {}
	if i < 0: s.tips["fight"] = LESSON.size()
	elif lesson() == i: s.tips["fight"] = i + 1
func eat(id: String) -> String:
	var v := eat_value(id)
	if v <= 0: return "You can't eat that."
	if float(s.en) >= float(max_en()) - 0.5: return "You're not hungry. Energy is full."
	if not inv_take("crops", id): return "You have none."
	s.en = minf(float(max_en()), float(s.en) + v); tip_done("tired")
	return "You eat the %s. +%d energy." % [item_name(id).to_lower(), v]

func weather_for(day: int) -> int:
	var d0: int = int(s.day)
	s.day = day
	var w := roll_weather()
	s.day = d0
	return w

# what comes out: jam, juice, flour... and aged roe from the jar
func machine_out(m: Dictionary, input: String) -> String:
	if input.begins_with("roe_"): return "aged_" + input
	return String(m.pre) + input

func machine_put(i: int, crop: String) -> String:
	var d: Dictionary = s.decor[i]
	var m: Dictionary = MACHINES[d.k]
	if String(d.get("in", "")) != "": return "It's busy."
	if not machine_accepts(m, crop): return "That doesn't go in a %s." % m.n.to_lower()
	if not inv_take("crops", crop): return "You have no %s." % crop
	d["in"] = crop; d["days"] = int(m.days)
	return "You put a %s in the %s. Ready in %d day%s." % [crop, m.n.to_lower(), int(m.days), "" if int(m.days) == 1 else "s"]

func machine_take(i: int) -> String:
	var d: Dictionary = s.decor[i]
	var m: Dictionary = MACHINES[d.k]
	if String(d.get("in", "")) == "" or int(d.get("days", 0)) > 0: return ""
	var input_crop: String = String(d["in"])
	var id: String = machine_out(m, input_crop)
	# Seed Maker: 1 crop → 1-3 seeds
	if m.get("seed", false):
		var r := randf()
		var count: int = 1 + int(r * 3)  # 1-3 seeds
		for n in count: inv_add("seeds", input_crop)
		d["in"] = ""; d["days"] = 0
		xp_add("farm", 8); stat_add("artisan")
		return "You take out %d %s seed%s." % [count, input_crop, "" if count == 1 else "s"]
	inv_add("crops", id)
	d["in"] = ""; d["days"] = 0
	xp_add("farm", 8); stat_add("artisan")
	return "You take out the %s." % item_name(id).to_lower()

func mail_add(from: String, text: String) -> void:
	if not s.has("mail"): s.mail = []
	s.mail.append({"who": from, "text": text})

func day_mail() -> void:
	if s.has("mail"): s.mail = s.mail.filter(func(m): return not String(m.who) in ["Lanternrest Herald", "Wick the hedge-witch", "Reminder"])      # yesterday's weather is no use to anybody
	var tm := weather_for(int(s.day) + 1)
	mail_add("Lanternrest Herald", "Tomorrow's weather: %s.%s" % [["clear skies", "rain (your crops water themselves)", "storms", "snow"][tm], " Stay off the hills." if tm == 2 else ""])
	var nd: int = int(s.day) % YEAR_DAYS + 1
	for id in BDAYS:
		if int(BDAYS[id]) == nd:
			var nm: String = "Dani" if id == "dani" else String(NPCS[id].n)
			mail_add("Reminder", "Tomorrow is %s's birthday. Gifts count triple." % nm)
	mail_add("Wick the hedge-witch", luck_name())
	if day_of_season() == SEASON_DAYS - 2:
		var nx: Array = CROP_ORDER.filter(func(c): return (season() + 1) % 4 in CROPS[c].se); var ns: String = String(SEASONS[(season() + 1) % 4])
		mail_add("Marta Reed", "It'll be %s in three days, and what doesn't like it won't last the night. Get your ripe ones in. I've got %s seed coming, if you want something to put after them." % [ns.to_lower(), " and ".join(nx.slice(0, 2))])
	if (int(s.day) + 1) % 7 == 0: mail_add("Elder Ashe", "Tomorrow is the Lantern Fair. Gifts mean double, and the shipping bin pays a quarter more.")

func set_flag(k: String) -> void:
	s.flags[k] = true

func flag_get(k: String) -> bool:
	return s.flags.get(k, false)

# ---------------------------------------------------------------- Lantern Quay (v0.63): the fish market, the light, Odo's boat
# The market swaps fish for things the farm uses and never pays gold, so it can't move the year's money. Three
# swaps a day, each good once: [give, how many, get kind, get, how many]
const QUAY_SWAPS := [["sardine", 3, "feed", "feed", 6], ["herring", 3, "seeds", "fert_quality", 2], ["mackerel", 2, "seeds", "fert_basic", 3], ["squid", 2, "seeds", "fert_deluxe", 1],
	["whelk", 3, "crops", "driftwood", 2], ["crab", 1, "seeds", "fert_retain", 1], ["prawn", 2, "stone", "stone", 8], ["pollack", 2, "seeds", "*", 3], ["gurnard", 2, "seeds", "*", 5],
	["seabass", 1, "seeds", "fert_deluxe", 1], ["blenny", 2, "feed", "feed", 8], ["wrasse", 2, "seeds", "*", 4], ["sardine", 2, "crops", "driftwood", 1], ["herring", 2, "stone", "stone", 5],
	["seabass", 2, "cards", "tide", 1], ["squid", 3, "cards", "tide", 1], ["pollack", 3, "cards", "tide", 1]]

func quay_swaps() -> Array:
	var ok: Array = []
	for i in QUAY_SWAPS.size():
		var f: Dictionary = FISH[QUAY_SWAPS[i][0]]
		if String(QUAY_SWAPS[i][2]) == "cards" and Cl.pack_pool("tide").is_empty(): continue
		if not f.has("se") or season() in (f.se as Array): ok.append(i)
	var out: Array = []
	var seen := {}
	var k: int = int(s.day) * 5
	while out.size() < 3 and seen.size() < ok.size():
		var i: int = ok[k % ok.size()]
		if not seen.has(i) and not out.any(func(j): return QUAY_SWAPS[j][0] == QUAY_SWAPS[i][0]): out.append(i)
		seen[i] = true; k += 1
	return out

func quay_seed() -> String:
	var cs: Array = CROP_ORDER.filter(func(c): return season() in (CROPS[c].se as Array))
	return String(cs[int(s.day) % cs.size()]) if not cs.is_empty() else "turnip"

func swap_text(i: int) -> String:
	var w: Array = QUAY_SWAPS[i]
	var got: String = String(w[3])
	if String(w[2]) == "cards": return "%d %s for a Tide pack of %d Summonforge cards" % [int(w[1]), item_name(String(w[0])).to_lower(), Cl.PACK_N]
	if got == "*": got = "%s seeds" % item_name(quay_seed()).to_lower()
	elif FERTILIZERS.has(got): got = String(FERTILIZERS[got].n).to_lower()
	elif got == "feed": got = "animal feed"
	else: got = item_name(got).to_lower() if got != "stone" else "stone"
	return "%d %s for %d %s" % [int(w[1]), item_name(String(w[0])).to_lower(), int(w[4]), got]

func swap_done(i: int) -> bool: return int(s.get("swap_day", {}).get(str(i), -1)) == int(s.day)

func swap_do(i: int) -> String:
	var w: Array = QUAY_SWAPS[i]
	if swap_done(i): return "That one's gone for today."
	if crops_of(String(w[0])) < int(w[1]): return "You need %d %s. You have %d." % [int(w[1]), item_name(String(w[0])).to_lower(), crops_of(String(w[0]))]
	take_any(String(w[0]), int(w[1]))
	match String(w[2]):
		"feed": s.feed = int(s.feed) + int(w[4])
		"stone": stone_add(int(w[4]))
		"cards": Cl.pack_add(String(w[3]), int(w[4]))
		_: inv_add(String(w[2]), quay_seed() if String(w[3]) == "*" else String(w[3]), int(w[4]))
	if not s.has("swap_day"): s["swap_day"] = {}
	s.swap_day[str(i)] = int(s.day)
	stat_add("swaps")
	return "Swapped: %s." % swap_text(i)

# tomorrow's weather as it will really be: the roll depends only on the day
func wx_ahead() -> int:
	var today: int = int(s.day)
	s.day = today + 1
	var w: int = roll_weather()
	s.day = today
	return w

# ---------------------------------------------------------------- wild things (v2.9): the field guide
# Every animal has three things worth writing down, and each is something it really does (world_wild.gd). You take a note by
# watching one while it's doing it. Nobody pays you for them. "st" keys are what the creature's up to when you look.
const NOTE_ORDER := ["doe", "buck", "hare", "fox", "snowfox", "crow", "frog", "gull", "turtle", "hart"]
const NOTES := {
	"doe": {"n": "Fallow doe", "where": "The Hartwood, Thornwood, and Brookside meadow early and late", "st": {
		"eat": ["grazing", "She takes a bite, looks up, chews, looks down. She never does two bites without the looking up. I tried it with a sandwich. It's exhausting."],
		"sleep": ["lying up", "They lie with their backs to each other so there's a pair of eyes on every side. Nobody told them who faces where."],
		"alert": ["she's seen you", "She knew I was there before I knew I was there. Both ears at me, and then one ear, and then, very slowly, she decided I'd do."]}},
	"buck": {"n": "Fallow buck", "where": "The Hartwood, and Thornwood at dusk", "st": {
		"eat": ["grazing", "All that on his head and he still has to get it under the brambles for the good bits. He's thought about it. He goes in backwards."],
		"sleep": ["lying up", "Asleep with his chin on the ground and his antlers propping him up like a deckchair."],
		"call": ["calling", "It isn't a roar. It's more like somebody moving a wardrobe. The does carried on eating. He did it again, louder."]}},
	"hare": {"n": "Brown hare", "where": "The farm's edges, the Hartwood warren, Thistledown", "st": {
		"eat": ["nibbling", "Flat to the ground with its ears down, going along the row like it's reading."],
		"call": ["sitting up", "Straight up on its back legs with its paws folded, like somebody waiting to be served."],
		"freeze": ["gone to ground", "The fox went one way and the hare went the other and then just stopped. I was looking right at it and I lost it twice."]}},
	"fox": {"n": "Red fox", "where": "The Hartwood and the farm's edges, dusk to dawn", "st": {
		"walk": ["on his rounds", "He puts his back feet exactly where his front feet were. One line of prints. You'd think he'd only got two legs."],
		"sleep": ["curled up", "Nose under the tail, both ears awake."],
		"stalk": ["after a hare", "Belly down, one foot at a time, for the whole length of the glade. He missed. He sat down straight away and washed, so nobody'd think he'd been trying."]}},
	"snowfox": {"n": "White fox", "where": "Highland Ridge, and the Hartwood in winter", "st": {
		"walk": ["trotting", "You don't see her. You see her shadow, and then you work backwards."],
		"idle": ["listening", "Head on one side, listening to something under the snow. I listened as well. I got a cold ear."],
		"sleep": ["curled up", "I walked round that snowdrift for a week before it yawned."]}},
	"crow": {"n": "Carrion crow", "where": "The fields, the village and the Hartwood, by day", "st": {
		"eat": ["picking about", "Turned over every leaf along the wall, one at a time, and put none of them back."],
		"idle": ["keeping watch", "There's always one who isn't eating. They take turns. I've never seen them discuss it."],
		"call": ["saying something", "Three caws, and a pause, and somebody in the next wood did three back. I did three. There was a long silence."]}},
	"frog": {"n": "Common frog", "where": "By any pond, spring to autumn", "st": {
		"idle": ["sitting", "Sat on a wet stone being a wet stone."],
		"walk": ["hopping", "It gathers itself up for ages and then goes about a foot. Then it looks astonished."],
		"call": ["singing", "The whole throat goes out like a bagpipe. It's not a big frog. It's a big noise with a frog holding on to it."]}},
	"gull": {"n": "Herring gull", "where": "Tidal Cove and Lantern Quay, by day", "st": {
		"walk": ["patrolling", "Up the beach and down the beach with its hands behind its back."],
		"eat": ["got something", "Got a crab. Dropped the crab. Was very surprised, all over again, to find a crab."],
		"call": ["wings out", "It opens both wings and tells everybody. There's nothing to tell. That's what it was telling them."]}},
	"turtle": {"n": "Pond turtle", "where": "The Hartwood mere and the fen, warm days", "st": {
		"walk": ["on its way", "It was on its way to the water when I got there, and it was on its way to the water when I left."],
		"idle": ["in the sun", "Neck right out, eyes shut, one back leg stuck straight out behind. I've never been that comfortable."],
		"sleep": ["shut", "It went in and closed up. I waited. I could hear it waiting as well."]}},
	"hart": {"n": "The white hart", "where": "The ruined temple, at the two ends of the day", "st": {
		"look": ["looking back", "He stops, and he looks to see if you're coming. I don't think it's a thing deer do. I didn't write anything else down that night."]}}}

func notes() -> Dictionary:
	if not s.has("notes"): s["notes"] = {}
	return s.notes

func note_has(k: String, st: String) -> bool: return (notes().get(k, []) as Array).has(st)
func note_wanted(k: String, st: String) -> bool: return NOTES.has(k) and NOTES[k].st.has(st) and not note_has(k, st)
func note_done(k: String) -> bool: return (notes().get(k, []) as Array).size() >= (NOTES[k].st as Dictionary).size()
func notes_n() -> int:
	var n := 0
	for k in notes(): n += (notes()[k] as Array).size()
	return n
func notes_total() -> int:
	var n := 0
	for k in NOTES: n += (NOTES[k].st as Dictionary).size()
	return n
func kinds_done() -> int:                   # the nine with a niche in the hall; the hart hasn't one
	var n := 0
	for k in NOTE_ORDER: if k != "hart" and note_done(k): n += 1
	return n

func note_add(k: String, st: String) -> bool:
	if not note_wanted(k, st): return false
	if not notes().has(k): notes()[k] = []
	(notes()[k] as Array).append(st); stat_add("notes")
	return true

# how far off they notice you, against how far they would if you were anybody else
func soft_foot() -> float: return (0.80 if flag_get("soft_boots") else 1.0) * (0.75 if int(s.get("hall_day", -1)) == int(s.day) else 1.0)
