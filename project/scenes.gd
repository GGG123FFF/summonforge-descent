extends Node
# ---------------------------------------------------------------- the scene engine (v0.46)
# Autoload Sc. One table of scenes replaces a pile of one-off scripts: each scene is a trigger, a cast,
# some lines and an outcome. The world asks Sc.due(trigger, room) when you walk into a place
# ("enter"), on the first quiet moment of each morning ("morning") and as each hour turns ("hour"),
# plays what comes back with say_lines, and then calls Sc.apply().
#
# A scene is either written out in full (lines, cast, fx) or built on the spot by a "make" function,
# for scenes whose words depend on the farm (births, Wick's check-up).
#
#   id      unique; also the save key
#   trig    "enter" | "morning" | "hour"
#   at      a room name ("" is the overworld), or "*" for anywhere
#   hours   [from, to) in game hours
#   seasons [0..3]          wx [0 clear, 1 rain, 2 storm, 3 snow]
#   hearts  {npc: hearts needed}     flag / noflag   a flag that must or must not be set
#   chance  0..1, rolled once a day (so walking in and out doesn't reroll it)
#   once    true: plays once ever. Otherwise "per": "day" | "season" | "year"
#   cast    [[npc, Vector2]] drawn in the room while it plays
#   fx      {gold, stone, ore, item: [id, n], friend: {npc: n}, flag, bump: key, love_all: n}

const BIRTH_LOVE := 20          # both parents at least this fond of you
const BIRTH_CHANCE := 0.3       # a winter morning with a pair ready: about a one-in-three chance
const CHECKUP_LOVE := 3
const YOUNG_N := {"hen": "chick", "duck": "duckling", "sheep": "lamb", "pig": "piglet", "goat": "kid", "cow": "calf",
	"highland": "calf", "ostrich": "ostrich chick", "horse": "foal"}
const BIRTH_NAMES := ["Bramble", "Clover", "Pudding", "Moss", "Thimble", "Barley", "Snowdrop", "Pippin", "Hazel", "Bluebell",
	"Fern", "Buttons", "Crumpet", "Mallow", "Teasel", "Sorrel", "Wren", "Parsnip", "Dandelion", "Nettle", "Frost", "Holly"]

const SCENES := [
	{"id": "births", "trig": "morning", "at": "*", "hours": [5, 12], "per": "day", "make": "make_birth"},
	{"id": "checkup", "trig": "morning", "at": "*", "hours": [5, 12], "per": "season", "make": "make_checkup"},
	{"id": "valley_feast", "trig": "morning", "at": "*", "hours": [6, 14], "once": true, "make": "make_feast"},
	# heart events that happen somewhere, not across a counter
	{"id": "he_bree_rail", "trig": "enter", "at": "pasture", "hearts": {"bree": 4}, "hours": [7, 18], "wx": [0, 1], "once": true,
		"cast": [["bree", Vector2(530, 372)]], "fx": {"friend": {"bree": 15}, "item": ["dish_tart", 1]},
		"lines": [["", "Bree is leaning on the show-ring hurdles, chin on her arms, watching nothing in particular."],
			["Bree", "My dad judged this show for thirty years. Never once gave his own cows a ribbon. Said it wouldn't be fair."],
			["Bree", "Mum said he just liked having something to grumble about."],
			["Bree", "I put the hurdles back up the spring after he went. Took me a week. Half of them were in the millpond."],
			["Bree", "Anyway. Your herd's looking well. He'd have grumbled at them, which is the best thing he ever said about anyone's."],
			["", "She pushes a paper parcel into your hands: a tart, still warm, wrapped in a show-day programme from years ago."]]},
	# ---- v1.1: later on, when they know you
	{"id": "he_ashe_choir", "trig": "enter", "at": "choir", "hearts": {"ashe": 6}, "hours": [7, 22], "once": true,
		"cast": [["ashe", Vector2(560, 440)]], "fx": {"friend": {"ashe": 20}, "item": ["lampglass", 2]},
		"lines": [["", "Ashe is standing in front of the picture with his hat in his hands. He doesn't turn round."],
			["Ashe", "I was the second one from the left. Not in the picture. In the class. They used to stand us in rows, just there, and we'd sing till our ears rang."],
			["Ashe", "They told us there were four who call. They never once said what the fifth one was for. I asked. I got the ruler."],
			["Ashe", "He's the one who goes to the door, isn't he? He stands in the middle and he hasn't got a lamp because he's got to have a hand free. To let people in."],
			["", "He puts his hat back on, and it takes him a couple of goes."],
			["Ashe", "Fifty years. I could have done with knowing that. Mind the step, it's still wet."]]},
	{"id": "he_bree_hall", "trig": "enter", "at": "harthall", "hearts": {"bree": 6}, "hours": [6, 21], "flag": "hart_done", "once": true,
		"cast": [["bree", Vector2(430, 440)]], "fx": {"friend": {"bree": 25}, "item": ["hazelnut", 3]},
		"lines": [["", "Bree is asleep in the straw with her mouth open. There's a doe asleep against her back. Neither of them's noticed the other one."],
			["", "You must have trodden on something, because one eye opens. The doe's."],
			["Bree", "...mm. Is it milking?"], ["", "You shake your head. You point, very slowly, behind her."],
			["Bree", "What. What is it. Is it a spider."], ["", "She turns round. For about as long as it takes to breathe in, the two of them are nose to nose."],
			["Bree", "(very, very quietly) Hello."],
			["", "The doe gets up, back end first, and steps over her, and goes up the stair without hurrying."],
			["Bree", "My mam used to say, if you ever get what you wanted when you were seven, don't shout. So I'm not going to."],
			["", "She lasts until you're both outside."]]},
	{"id": "he_fenn_fall", "trig": "enter", "at": "fallcave", "hearts": {"fenn": 6}, "hours": [8, 20], "once": true,
		"cast": [["fenn", Vector2(720, 420)]], "fx": {"friend": {"fenn": 20}, "item": ["skysilver", 1]},
		"lines": [["", "Fenn is soaked to the skin, holding a candle up to the wall and beaming at it."],
			["Fenn", "Four hundred and eleven! I've been up here since breakfast. Four hundred and eleven people have climbed up here and got wet and written their names down."],
			["Fenn", "It isn't in any of my books. I've got nine books about this valley and they're all about kings. Nobody thought to mention that everybody comes and does this."],
			["Fenn", "I'm not going to move it. You can't move it. It's a wall. I think that might be what I like about it."],
			["", "There's a small new name near the bottom, very neat, and next to it a gap about the size of yours."],
			["Fenn", "I left you some room. If you want it. I brought the good chisel."]]},
	{"id": "he_bree_glade", "trig": "enter", "at": "glade", "hearts": {"bree": 7}, "flag": "ending", "hours": [7, 19], "once": true,
		"cast": [["bree", Vector2(560, 430)]], "fx": {"friend": {"bree": 20}, "item": ["honey", 1]},
		"lines": [["", "Bree is lying on her back in the grass with a deer standing over her. The deer looks as surprised as you are."],
			["Bree", "Don't move. She walked up. She just walked up. They never used to come near, not any of them, not even in Dad's day."],
			["Bree", "He used to say the wild ones could hear something we couldn't. I thought it was one of his things."],
			["Bree", "I think it's stopped. I think whatever it was, it's stopped, and they've been waiting all this time to come and say hello."],
			["", "The deer sneezes on her."], ["Bree", "Best day of my life. I mean it. Have you got a hanky?"]]},
	{"id": "he_odo_isle", "trig": "enter", "at": "isle", "hearts": {"odo": 7}, "flag": "lantern_lit", "hours": [16, 23], "once": true,
		"cast": [["odo", Vector2(740, 470)]], "fx": {"friend": {"odo": 20}, "item": ["pearl", 1]},
		"lines": [["", "Odo has brought two chairs out to the lantern. One of them's got a cushion on it. He nods at that one."],
			["Odo", "I've sat out here every night for nine years. Never thought to bring a second chair."], ["", "The light goes round. You watch it go. It's a long time before he says anything else."],
			["Odo", "My wife used to do the crossword out here. She'd read me the clues. I never got one. I don't think she wanted me to, I think she just liked saying them."],
			["Odo", "Seven letters. 'It's no trouble.'"], ["", "Neither of you gets it. It's a good evening."]]},
	{"id": "he_tolly_bank", "trig": "enter", "at": "pasture", "hearts": {"tolly": 3}, "hours": [6, 20], "once": true,
		"cast": [["tolly", Vector2(720, 420)]], "fx": {"friend": {"tolly": 15}, "gold": 150},
		"lines": [["", "Tolly is sitting on the millpond bank with a stick for a rod and no hook on the line."],
			["Tolly", "Gran said you don't always fish to catch anything. Sometimes you fish so you've got a reason to sit still."],
			["Tolly", "I tried telling Mum that when I was meant to be at lessons. Didn't work."],
			["Tolly", "There's a big one in here. I've seen it turn over, all silver, like a plate somebody dropped."],
			["Tolly", "If you ever catch it, don't sell it to Odo. He'd only put it in a pie."],
			["", "He presses a handful of coins on you. \"For bait. Proper bait. Not the stuff Odo sells.\""]]},
	{"id": "tolly_log", "trig": "enter", "at": "pasture", "flag": "catch_log_full", "hours": [6, 20], "once": true,
		"cast": [["tolly", Vector2(720, 420)]], "fx": {"friend": {"tolly": 30}, "flag": "tolly_lure"},
		"lines": [["", "Tolly is on the millpond bank again, a battered notebook open on his knees: your catch log, copied out in his own hand."],
			["Tolly", "Every one. Minnow to the queen. Gran had a log like this. She got to thirty-one and said that was plenty for anyone."],
			["Tolly", "You didn't stop at plenty."],
			["Tolly", "This was hers. Her lucky lure. It's never caught her anything, she said, but the fish come quicker to it, out of nosiness."],
			["", "He presses a small painted lure into your palm, chipped and well loved."],
			["", "(Tolly's lure: every bite comes a little sooner.)"]]},
	{"id": "he_brann_marks", "trig": "enter", "at": "quarry", "hearts": {"brann": 4}, "hours": [7, 19], "once": true,
		"cast": [["brann", Vector2(210, 704)]], "fx": {"friend": {"brann": 15}, "stone": 40},
		"lines": [["", "Brann is standing at the wall by the bridge with his hand flat on the stone, like he's taking its pulse."],
			["Brann", "See these? Banker marks. Every mason cut his own sign into the blocks he dressed, so he'd be paid for them."],
			["Brann", "That one's my grandfather's. The wheel with the notch. That's his, and that's his, and that one."],
			["Brann", "Half the walls in the village have his wheel in them somewhere, facing in where nobody looks."],
			["Brann", "Here. My lads cut this lot square last week and I've nowhere to put it. You've a farm to wall in."],
			["", "Forty dressed stones are waiting at the quarry mouth. One of them has a little notched wheel cut into it."]]},
	{"id": "he_pip_map", "trig": "enter", "at": "quarry", "hearts": {"pip": 3}, "hours": [8, 20], "once": true,
		"cast": [["pip", Vector2(222, 706)]], "fx": {"friend": {"pip": 15}, "gold": 200, "flag": "pip_vault_rumour"},
		"lines": [["", "Pip is crouched against the quarry wall with a lantern and a sheet of paper, drawing very fast."],
			["Pip", "Don't step there. Or there. Actually, just stand still, you're casting a shadow on my wall."],
			["Pip", "The guild kept a strongroom in these hills, back when there were thirty of us and not three. Nobody wrote down where."],
			["Pip", "These tunnels run further than anyone's mapped. I think it's behind that thing you woke up."],
			["Pip", "Here. For keeping quiet about it. The guild pays its debts, eventually."],
			["", "Pip folds the map away before you can see much of it. You did catch the word VAULT, underlined twice."]]},
]

# ---- state, all in G.s.scenes: {id: last day or season key it played}
func state() -> Dictionary:
	if not G.s.has("scenes"): G.s["scenes"] = {}
	return G.s.scenes

func period_key(per: String) -> String:
	match per:
		"day": return "d%d" % int(G.s.day)
		"season": return "s%d_%d" % [G.year_of(), G.season()]
		"year": return "y%d" % G.year_of()
	return "once"

func played(sc: Dictionary) -> bool:
	var st := state()
	if not st.has(String(sc.id)): return false
	if bool(sc.get("once", false)): return true
	return String(st[String(sc.id)]) == period_key(String(sc.get("per", "day")))

# a roll that stays the same all day for a scene, so a door can't be used to fish for it
func day_roll(id: String) -> float:
	return float(absi(hash("%s:%d:%d" % [id, int(G.s.day), int(G.s.get("seed", 0))])) % 10000) / 10000.0

func ok(sc: Dictionary, trig: String, room: String) -> bool:
	if String(sc.trig) != trig or played(sc): return false
	var at: String = String(sc.get("at", "*"))
	if at != "*" and at != room: return false
	if sc.has("hours"):
		var h: float = float(G.s.time)
		if h < float(sc.hours[0]) or h >= float(sc.hours[1]): return false
	if sc.has("seasons") and not G.season() in sc.seasons: return false
	if sc.has("wx") and not int(G.s.wx) in sc.wx: return false
	for npc in sc.get("hearts", {}):
		if G.hearts(String(npc)) < int(sc.hearts[npc]): return false
	if sc.has("flag") and not G.flag_get(String(sc.flag)): return false
	if sc.has("noflag") and G.flag_get(String(sc.noflag)): return false
	if sc.has("chance") and day_roll(String(sc.id)) >= float(sc.chance): return false
	return true

# the first scene due here and now, filled in ready to play ({} if none)
func due(trig: String, room: String) -> Dictionary:
	for sc in SCENES:
		if not ok(sc, trig, room): continue
		var d: Dictionary
		if sc.has("make"):
			d = call(String(sc.make))
			if d.is_empty(): continue
		else:
			d = {"lines": sc.lines, "fx": sc.get("fx", {}), "cast": sc.get("cast", [])}
		d["id"] = sc.id
		d["per"] = String(sc.get("per", "day"))
		d["once"] = bool(sc.get("once", false))
		if not d.has("cast"): d["cast"] = []
		return d
	return {}

func mark(d: Dictionary) -> void:
	state()[String(d.id)] = "once" if bool(d.get("once", false)) else period_key(String(d.get("per", "day")))

# applies the outcome and returns a line or two saying what you got
func apply(d: Dictionary) -> Array:
	mark(d)
	var fx: Dictionary = d.get("fx", {})
	var got: Array = []
	if fx.has("gold"): G.s.gold += int(fx.gold); got.append("+%dg" % int(fx.gold))
	if fx.has("stone"): G.stone_add(int(fx.stone)); got.append("+%d stone" % int(fx.stone))
	if fx.has("ore"): G.s.ore = int(G.s.ore) + int(fx.ore); got.append("+%d ore" % int(fx.ore))
	if fx.has("item"): G.inv_add("crops", String(fx.item[0]), int(fx.item[1])); got.append("+%d %s" % [int(fx.item[1]), G.item_name(String(fx.item[0]))])
	for npc in fx.get("friend", {}): G.add_friend(String(npc), int(fx.friend[npc]))
	if fx.has("flag"): G.set_flag(String(fx.flag))
	if fx.has("bump"): St.bump(String(fx.bump))
	if fx.has("love_all"):
		for a in G.s.herd: a.love = int(a.get("love", 0)) + int(fx.love_all)
	if fx.has("birth"): birth_apply(fx.birth)
	G.stat_add("scenes")
	G.save()
	return got

# ---------------------------------------------------------------- births (winter only)
func births() -> Dictionary:
	if not G.s.has("births"): G.s["births"] = {}
	return G.s.births

func birth_key(k: String) -> String:
	return "%d_%s" % [G.year_of(), k]

# the kind that could give birth this morning, or "": winter, room to spare, two fond adults,
# and none of that kind born yet this winter
func birth_kind() -> String:
	if G.season() != 3: return ""
	if G.s.herd.size() >= G.capacity(): return ""
	var fond := {}
	for a in G.s.herd:
		if bool(a.get("yg", false)) or int(a.get("love", 0)) < BIRTH_LOVE: continue
		fond[a.k] = int(fond.get(a.k, 0)) + 1
	var ks: Array = fond.keys()
	ks.sort()
	for k in ks:
		if int(fond[k]) >= 2 and not births().has(birth_key(String(k))): return String(k)
	return ""

func birth_names() -> Array:
	var used := {}
	for a in G.s.herd: used[String(a.get("name", ""))] = true
	var out: Array = []
	var start: int = absi(hash("%d:%d" % [int(G.s.day), G.s.herd.size()])) % BIRTH_NAMES.size()
	for i in BIRTH_NAMES.size():
		var nm: String = BIRTH_NAMES[(start + i) % BIRTH_NAMES.size()]
		if not used.has(nm): out.append(nm)
		if out.size() == 3: break
	return out

func make_birth() -> Dictionary:
	var k := birth_kind()
	if k == "" or day_roll("births:" + k) >= BIRTH_CHANCE: return {}
	var mother: Dictionary = {}
	for a in G.s.herd:
		if a.k == k and not bool(a.get("yg", false)) and int(a.get("love", 0)) >= BIRTH_LOVE: mother = a; break
	var mn: String = String(mother.get("name", "your %s" % k))
	var yn: String = String(YOUNG_N.get(k, "young %s" % k))
	var where: String = "barn" if int(mother.get("pen", 0)) == 3 else "shed"
	return {"lines": [["", "There's a new sound coming from the %s this morning. A thin, indignant little noise." % where],
			["", "A %s, all legs and surprise, pressed up against %s. Born in the night, warm and dry and already hungry." % [yn, mn]],
			["", "It's yours to name."]],
		"fx": {"birth": {"k": k, "sh": String(mother.get("sh", "")), "pen": int(mother.get("pen", 0))}},
		"names": birth_names(), "young": yn}

func birth_apply(b: Dictionary) -> void:
	var k: String = String(b.k)
	births()[birth_key(k)] = int(G.s.day)
	var pen: int = int(b.get("pen", 0))
	if pen != 3 and G.outdoor_count() >= G.outdoor_cap(): pen = 3
	if pen == 3 and G.s.herd.size() - G.outdoor_count() >= G.capacity() - G.outdoor_cap(): pen = 0
	G.s.herd.append({"k": k, "fed": false, "ready": false, "pet": false, "love": 10, "sh": String(b.sh), "yg": true, "age": 0, "pen": pen, "name": ""})
	G.stat_add("births")

# the naming menu sets this on the newest animal
func name_newest(nm: String) -> void:
	for i in range(G.s.herd.size() - 1, -1, -1):
		if bool(G.s.herd[i].get("yg", false)) and String(G.s.herd[i].get("name", "")) == "":
			G.s.herd[i].name = nm
			return

# ---------------------------------------------------------------- Wick's check-up
# The first wet morning of each season (rain, a storm, or snow in winter), Wick looks your animals over.
# Positive only: nothing is ever wrong, he just knows them all by name by the end of it.
func make_checkup() -> Dictionary:
	if G.s.herd.is_empty(): return {}
	if not int(G.s.wx) in [1, 2, 3]: return {}
	var winter: bool = G.season() == 3
	var lines: Array = [["", "Wick shakes the %s off his hood at your gate." % ("snow" if int(G.s.wx) == 3 else "rain")],
		["Wick", "Weather like this, I do my rounds. Let's have a look at them."]]
	if winter:
		# winter's round is the long one: in the barn with the lamp lit, every animal by name
		lines = [["", "Wick comes in out of the snow and stamps his boots on the barn step. He's brought a flask of something hot."],
			["Wick", "Winter's the round I like best. Everyone's in, nobody's in a hurry, and you can hear them breathing."],
			["", "He goes along the stalls with the lamp, one by one, taking his time."]]
	var shown := 0
	for a in G.s.herd:
		if shown >= (14 if winter else 6): break
		var nm: String = String(a.get("name", "")) if String(a.get("name", "")) != "" else "Your %s" % String(YOUNG_N.get(a.k, a.k)) if bool(a.get("yg", false)) else "Your %s" % a.k
		lines.append(["Wick", "%s: %s. %s" % [nm, G.love_band(a).split(" (")[0].to_lower(), checkup_note(a)]])
		shown += 1
	if G.s.herd.size() > shown: lines.append(["Wick", "And the other %d are as well as these. Good eyes, good coats." % (G.s.herd.size() - shown)])
	if winter:
		lines.append(["Wick", "They know whose barn this is. That's not nothing, you know. Most places, they don't."])
		lines.append(["", "He leaves the flask on the barn shelf for you. (Every animal +%d love.)" % (CHECKUP_LOVE + 2)])
		return {"lines": lines, "fx": {"love_all": CHECKUP_LOVE + 2, "friend": {"wick": 8}}}
	lines.append(["", "Wick gives every one of them a scratch behind the ears on his way out. (Every animal +%d love.)" % CHECKUP_LOVE])
	return {"lines": lines, "fx": {"love_all": CHECKUP_LOVE, "friend": {"wick": 5}}}

func checkup_note(a: Dictionary) -> String:
	if bool(a.get("yg", false)): return "Growing well. Keep the trough full and they'll do the rest."
	var l: int = int(a.get("love", 0))
	if l >= 32: return "Couldn't ask for better. That one would follow you into the sea."
	if l >= 20: return "Glossy. Whatever you're doing, keep doing it."
	if l >= 10: return "Settling in. A bit more time at grass would suit."
	return "A touch shy still. A scratch each morning and they come round."

# ---------------------------------------------------------------- the Valley Record's feast (v0.48)
# At 100% the whole valley turns out. Once, ever; the record then stays on the title screen.
func make_feast() -> Dictionary:
	if G.valley_pct() < 99.95: return {}
	return {"lines": [["", "There's a lantern on every post down the lane this morning, and a long table in the middle of the plaza."],
			["Marta Reed", "Don't look at me like that. It was Ashe's idea. I only did the tarts."],
			["Elder Ashe", "Every field turned, every page filled, every door in this valley opened again. We wanted you to know we noticed."],
			["Brann the Smith", "Sit down before Odo eats the lot."],
			["", "The feast runs until the lanterns burn down. Somebody starts a song. Nobody can remember all the words, and nobody minds."],
			["", "The Valley Record stands at 100%."]],
		"fx": {"flag": "valley_record_done", "item": ["dish_feast", 1], "friend": {"ashe": 10, "marta": 10, "brann": 10}}}
