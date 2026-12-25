extends "res://world_under.gd"
# v3.7: the main story, told to your face. The four guardians' last words and what you say back (FAREWELL, G.s.fw), the circles waking
# (`awaken`), the Quiet Hearth's suppers (G.C2_SAY), and lending a hand on work that used to be only "give it a day" (`hand_*`, the "hand"
# of a wait stage in stories.gd). chapter_check() is here: a chapter's title is the promise at its start, not the label at its end.

const FAREWELL := [
	{"who": "Aldric", "lines": [["", "He doesn't fall. He sits down with his back against the door, the way you would at the end of a shift."], ["Aldric", "Is it morning?"],
			["Aldric", "I had a house. Up by the pass. There's a roof on it I never got round to."]],
		"ask": "He's asking about your house.", "opt": [
			{"id": "leak", "label": "\"It still leaks. Over the pantry.\"", "say": [["Aldric", "Over the pantry."], ["", "He laughs. It takes him by surprise. It's been fifty years, and most of it's dust."], ["Aldric", "Put a bowl under it. That's what I did."]],
				"ashe": [["Elder Ashe", "A bowl. That was my bowl. That was my good bowl."]]},
			{"id": "roof", "label": "\"I'll see to it.\"", "say": [["Aldric", "You'll want a dry day, and somebody to hold the ladder."], ["Aldric", "I always said I'd do it when I'd somebody to hold the ladder."]],
				"ashe": [["Elder Ashe", "I'd have held the ladder. He never asked. He only ever said he'd get round to it."]]},
			{"id": "door", "label": "\"You can put the door down now.\"", "say": [["", "He looks at his hands. They're still flat against the wood."], ["Aldric", "Can I? ...You'll say, if I can't."]],
				"ashe": [["Elder Ashe", "I told him that, the night it happened. I said, you can put it down now. He said, in a minute."]]}],
		"end": "When you look again there's a crown on the floor, and nobody under it.",
		"hook": "The next one won't want to talk. She's a crew to think of.", "next": "Chapter 3: Nobody Leaves the Ship", "gold": 150},
	{"who": "Veyra", "lines": [["", "The water goes out from under her. She stands to attention in what's left of it."], ["Veyra", "Crew of forty-one. All aboard. I'll not have it said I left one behind."],
			["", "In the dark behind her, forty-one lanterns are waiting to see what she does."]],
		"ask": "She's waiting for an order. Nobody's given her one in fifty years.", "opt": [
			{"id": "leave", "label": "\"Shore leave, Captain. All hands.\"", "say": [["Veyra", "All hands."], ["", "She says it again, quieter, to see how it sounds."], ["Veyra", "You heard. Mind the step. It's always the step."]],
				"ashe": [["Elder Ashe", "I'll bet she made them wipe their feet."]]},
			{"id": "first", "label": "\"They'd follow you off.\"", "say": [["Veyra", "..."], ["Veyra", "Nobody ever said it could be me first."]],
				"ashe": [["Elder Ashe", "She always would wait to be asked. She stood on that quay for an hour once, because nobody'd said come in."]]},
			{"id": "crew", "label": "\"What are they like?\"", "say": [["Veyra", "Perrin sings. Badly. Old Dace cheats at cards and thinks I can't see him. There's a lad, Wil, who's never once been sick."], ["Veyra", "He'd like to see a field, would Wil. He's always on about it."]],
				"ashe": [["Elder Ashe", "Wil Harper. We were at school. He'd got my penknife."]]}],
		"end": "The lanterns go past you up the stair, one at a time. Hers is last.",
		"hook": "After her, it's the one who wouldn't give up her seed. I was angry with her for years. If you get the chance, tell her she was right.", "next": "Chapter 4: What She Kept", "gold": 200},
	{"who": "Thornmother", "lines": [["", "She folds up small, the way a plant does at night. One hand stays shut."], ["Thornmother", "They said, give us everything you've got, and it'll never be winter. I gave them everything. I kept one."], ["Thornmother", "Is it still winter?"]],
		"ask": "She's holding out her fist. It's shaking.", "opt": [
			{"id": "plant", "label": "Take the seed, to plant by your door", "say": [["Thornmother", "Somewhere there's people going in and out."], ["", "It's no bigger than a lentil. It's the heaviest thing you've ever been handed."]],
				"ashe": [["Elder Ashe", "By your door. By Aldric's door. ...No. That's about right, that is."]]},
			{"id": "keep", "label": "Close her hand round it again", "say": [["Thornmother", "You don't want it?"], ["", "You shake your head."], ["Thornmother", "Nobody's ever not wanted it."]],
				"ashe": [["Elder Ashe", "Fifty years I've wanted to know what was in that hand. She held it out to you, and you didn't look."], ["Elder Ashe", "I think you might be better at this than I was."]]},
			{"id": "right", "label": "\"Ashe says you were right.\"", "say": [["Thornmother", "The boy with the coat. He shouted at me. He was crying, so I didn't mind it."], ["Thornmother", "Tell him it was a marigold. It was only ever a marigold."]],
				"ashe": [["", "He doesn't say anything for a long time."], ["Elder Ashe", "A marigold."]]}],
		"end": "Something green comes up between the stones where she was. It has a look round, and decides to wait for spring.",
		"hook": "One left. He built it, the thing that couldn't forget. I'd like to be able to tell you he was wicked.", "next": "Chapter 5: The Last Thread", "gold": 250},
	{"who": "Vazgul", "lines": [["", "Vazgul lets go of the hammer. The Forge goes on glowing for a while, the way a stove does after supper, and then it doesn't."],
			["Vazgul", "I'd lost my wife. I couldn't think what her voice was like. So I made something that wouldn't forget. That's all it was for."], ["Vazgul", "That's the last of it, in your hand. The thread. I can't see it from here. Is it warm?"]],
		"ask": "He'd like to know.", "opt": [
			{"id": "feel", "label": "Hold it where he can feel it", "say": [["", "You put your hand against his. He keeps very still."], ["Vazgul", "There she is."]]},
			{"id": "warm", "label": "\"It's always been warm.\"", "say": [["Vazgul", "Then a bit of it worked. I did one thing right, and I went and buried it under all the rest."]]},
			{"id": "tongs", "label": "\"Those are Brann's dad's tongs.\"", "say": [["Vazgul", "He only lent me them."], ["Vazgul", "Tell him I kept them oiled."], ["", "(You have the tongs. Brann will want to see them.)"]]}],
		"end": "He goes out last, like somebody checking the lamps.",
		"hook": "That's all four of them home. Now you. After dark, by the well, all of us. There's something in this coat I've been meaning to show somebody.", "next": "Chapter 6: The Last Calling", "gold": 0}]
var fw := -1            # which guardian's in front of you (0-3), -1 none
var fw_a := 1.0         # how much of them's left
var fw_go := false
var fw_q: Array = []
var fw_step := ""       # "ask" while the question's up: backing out of it only asks again

func fw_did(i: int) -> String: return String((G.s.get("fw", {}) as Dictionary).get("k%d" % i, ""))
func sayl(rows: Array) -> Array: return rows.map(func(r): return {"t": "say", "who": String(r[0]), "text": String(r[1])})

func chapter_check() -> bool:
	while int(G.s.chapter) >= 2 and int(G.s.chapter) <= 5 and int(G.s.bosses) >= int(G.s.chapter) - 1:
		var i: int = int(G.s.chapter) - 2
		G.s.gold += int(FAREWELL[i].gold); G.s.chapter = int(G.s.chapter) + 1; fw_q.append(i)
	if fw_q.is_empty(): return false
	G.save(); farewell(); return true

func farewell() -> void:
	fw = int(fw_q.pop_front()); fw_a = 1.0; fw_go = false; fw_step = ""; toast_t = 0.0
	run_cs([{"t": "wait", "d": 0.9}] + sayl(FAREWELL[fw].lines))
	cs_on_done = farewell_ask

func farewell_ask() -> void:
	fw_step = "ask"
	open_menu(String(FAREWELL[fw].ask), FAREWELL[fw].opt.map(func(q): return {"label": q.label, "id": q.id}), func(c):
		fw_step = ""; farewell_said(String(c)); return false)
	menu_dy = 268.0

func farewell_said(c: String) -> void:
	var F: Dictionary = FAREWELL[fw]; var op1: Dictionary = {}
	for q in F.opt: if String(q.id) == c: op1 = q
	if not G.s.has("fw"): G.s["fw"] = {}
	G.s.fw["k%d" % fw] = c; G.save()
	var st: Array = sayl(op1.say) + [{"t": "call", "f": func(): fw_go = true; Sfx.play("levelup", -8.0)}] + sayl([["", F.end]]) + [
		{"t": "dark", "to": 1.0, "d": 1.0},
		{"t": "call", "f": func(): fw = -1; op = {"ashe": P.pos + Vector2(74, 4), "af": Vector2.LEFT, "am": false}; P.face = Vector2.RIGHT; cam_pos = P.pos + Vector2(36, 40)},
		{"t": "dark", "to": 0.0, "d": 1.0}]
	if op1.has("ashe"): st += sayl([["", "Ashe is at the top of the stair with his lamp. He doesn't ask. You tell him anyway."]]) + sayl(op1.ashe)
	else: st += sayl([["", "Ashe is at the top of the stair. He's put his lamp down, so as to have both hands free."]])
	st += sayl([["Elder Ashe", F.hook]]) + [{"t": "title", "text": "%s|%s" % [F.next, "Be by the well in Lanternrest after dark" if fw == 3 else "The %s circle is waking in the Lost Temple" % G.EL_NAME[fw + 1]], "d": 4.5}]
	run_cs(st); cs_on_done = farewell_done.bind(int(F.gold))

func farewell_done(gold: int) -> void:
	fw = -1; op = {}; fade_to = 0.0; fw_step = ""
	if not fw_q.is_empty(): farewell(); return
	if gold > 0: toast("There was a purse by the door, with your name on it. +%dg" % gold, 4.0)

func vx_tick(dt: float) -> void:
	super(dt)
	if fw_step == "ask" and mode == "play": farewell_ask()

func _process(dt: float) -> void:
	quiet = fw >= 0
	super(dt)
	if fw_go: fw_a = maxf(0.0, fw_a - dt * 0.7)

# nothing else in the world while they're talking: their seal, a bit of light, them and you
func draw_hud(o: Vector2, f: Font) -> void:
	if fw >= 0 and not photo:
		var t := float(Time.get_ticks_msec()); var c := o + Vector2(640, 212); var col: Color = EL_COL[int(G.BOSSES[fw].el)]
		draw_rect(Rect2(o - Vector2(20, 20), Vector2(1320, 760)), Color(0.018, 0.02, 0.035))
		draw_texture_rect_region(Art.tex("descent.png"), Rect2(c - Vector2(330, 160), Vector2(660, 440)), Rect2(960.0 + float(fw % 2) * 192.0, float(fw / 2) * 192.0, 192, 192), Color(1, 1, 1, 0.20 + 0.05 * sin(t / 900.0)))
		for k in 12: draw_circle(c + Vector2(40, 10), 40.0 + float(k) * 17.0, Color(col.lerp(Color(1.0, 0.86, 0.6), 0.5), 0.016))
		for k in 9:
			var pr: float = fmod(t / 5200.0 + float(k) * 0.137, 1.0)
			draw_rect(Rect2(c + Vector2(sin(float(k) * 2.4) * 190.0, 90.0 - pr * 190.0), Vector2(3, 3)), Color(col.lightened(0.4), (1.0 - pr) * 0.6))
		if fw == 1:      # her crew
			for k in 41: draw_circle(c + Vector2(250.0 + fmod(float(k) * 61.0, 330.0), -110.0 + fmod(float(k) * 37.0, 190.0)), 2.6, Color(1.0, 0.84, 0.5, (0.30 + 0.25 * sin(t / 400.0 + float(k))) * (1.0 if not fw_go else clampf(fw_a * 41.0 - float(k), 0.0, 1.0))))
		Art.shadow(self, c + Vector2(110, 78), 56.0, 0.4 * fw_a); Art.shadow(self, c + Vector2(-110, 78), 30.0, 0.4)
		Art.mon(self, String(G.realm(fw * 5 + 5).boss), c + Vector2(110, 84), -1.0, "idle", 0.0, t * 0.5, Color(1.15, 1.5, 1.05, fw_a) if fw == 2 else Color(1.38, 1.32, 1.42, fw_a), 2.9)
		Art.person(self, G.look_sheet(), c + Vector2(-110, 84), Vector2.RIGHT, false, t, 4.0)
	super(o, f)

# ---- the circles wake
const WAKE := [
	[["", "It isn't a voice. It's warmth, all the way up your arm, like picking up a cup somebody's just poured."], ["", "A long way down, under the stones, something has noticed that you're listening."]],
	[["", "The water in the channel stands up, very slightly, the way a dog does when it hears its name."], ["", "You can taste salt. You think of everybody you've ever waved off."]],
	[["", "For a moment there's no wind anywhere in the valley. Every leaf waits. Then it comes past you, and it takes your hat."], ["", "You get the hat back. It's been put on straighter than you had it."]],
	[["", "Nothing happens. You go on standing there. You start thinking about your tea."], ["", "Then the ground leans up against your feet, like a cow."]]]
func awaken(i: int) -> void:
	var first: bool = not G.s.ch1_done; var col: Color = EL_COL[i]; var c: Vector2 = CIRCLES[i]; var ret: Vector2 = cam_pos
	G.s.runes[i] = true; G.s.elems[i] = true
	if first: G.s.elem_sel = i
	var steps: Array = [{"t": "pan", "to": c, "d": 0.8},
		{"t": "call", "f": func(): for k in pil_n(i): fx_burst(pillar_pos(c, k, pil_n(i)), col, 4, 30.0, 20.0)}, {"t": "wait", "d": 0.4},
		{"t": "call", "f": func(): fx_burst(c, col, 26, 130.0, 90.0); shake(5.0); Sfx.play("levelup", 2.0)}, {"t": "flash", "d": 0.8}] + sayl(WAKE[i])
	if first:
		G.s.ch1_done = true; G.s.chapter = 2
		steps.append_array([{"t": "dark", "to": 1.0, "d": 0.9},
			{"t": "call", "f": func(): cs_from = P.pos; P.pos = GATE + Vector2(0, 40); cam_pos = GATE + Vector2(0, -160); op = {"ashe": GATE + Vector2(96, 44), "af": Vector2.UP, "am": false}},
			{"t": "dark", "to": 0.0, "d": 0.9},
			{"t": "say", "who": "", "text": "Below the village, Ashe has come down with his lamp, the way he does every night, to see that the gate's shut."}, {"t": "wait", "d": 0.5},
			{"t": "call", "f": func(): shake(7.0); fx_burst(GATE + Vector2(-70, -20), Color("d8b05a"), 16, 90.0, 70.0); fx_burst(GATE + Vector2(70, -20), Color("d8b05a"), 16, 90.0, 70.0); Sfx.play("boom", 1.0)},
			{"t": "flash", "d": 0.5}, {"t": "call", "f": func(): fx_burst(GATE, Color(0.6, 0.75, 1.0), 20, 50.0, 110.0)}, {"t": "wait", "d": 0.9},
			{"t": "say", "who": "Elder Ashe", "text": "Well. That's that job gone, then."},
			{"t": "call", "f": func(): op["af"] = Vector2.DOWN},
			{"t": "say", "who": "Elder Ashe", "text": "There's four of them still at their posts down there. The first's called Aldric. You're sleeping in his house."},
			{"t": "dark", "to": 1.0, "d": 0.8}, {"t": "call", "f": func(): P.pos = cs_from; cs_from = Vector2.ZERO; cam_pos = ret; op = {}}, {"t": "dark", "to": 0.0, "d": 0.8},
			{"t": "title", "text": "Chapter 2: The Man Who Held the Door|The Descent is open, below the village", "d": 4.5}])
	G.save(); run_cs(steps)
	cs_on_done = func(): op = {}; fade_to = 0.0; toast("%s is awake (%d of 4). Pick it with %s in a fight: foes weak to it take more." % [G.EL_NAME[i], G.s.elems.count(true), Inp.pname("elem") if Inp.pad_last else Inp.glyph("elem")], 5.0)

# ---- things that come of what you said
const TOLD := {"leak": [["Wick", "What did he say? My grandad. ...A bowl?"], ["Wick", "I've GOT the bowl. Gran left it me. I keep lint in it. I never knew what it was for."]],
	"roof": [["Wick", "He asked about the roof?"], ["Wick", "Gran used to say that. 'He'll get round to it.' She was still saying it when I was ten."], ["Wick", "I'll hold the ladder. I'm terrified of ladders. I'll hold it."]],
	"door": [["Wick", "Did he put it down? The door?"], ["", "You tell him yes."], ["Wick", "Good. That's... good. I'd have drawn you something, but my hands aren't working. Here. Drink the tea."]]}
func npc_talk(id: String) -> void:
	if id == "wick" and fw_did(0) != "" and not G.flag_get("fw_wick"): G.set_flag("fw_wick"); G.add_friend("wick", 15); G.save(); tell(TOLD[fw_did(0)]); return
	if id == "brann" and fw_did(3) == "tongs" and not G.flag_get("fw_tongs"):
		G.set_flag("fw_tongs"); G.add_friend("brann", 20); G.save()
		tell([["Brann the Smith", "Those are my dad's."], ["", "You tell him they've been kept oiled."], ["Brann the Smith", "..."], ["Brann the Smith", "Fifty years. He oiled them."], ["", "He hangs them on the nail by the forge. Then he takes them down again, and uses them."]]); return
	super(id)
func tell(rows: Array, done: Callable = Callable()) -> void: say_lines(rows.map(func(r): return {"who": String(r[0]), "text": String(r[1])}), done)

func vx_world_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	if fw_did(2) == "plant" and vis.grow(80).has_point(HOUSE_DOOR): ds.append({"y": HOUSE_DOOR.y + 10.0, "k": "ftree", "nm": "fu_pl_daisy", "p": HOUSE_DOOR + Vector2(-34, 10), "sc": 1.6, "mod": Color(1.0, 0.72, 0.22)})

# who comes up the stair at the end, by what you said to them
func ending_guests() -> Array:
	var a: String = {"leak": "A king, who looks up at your roof on his way past and shakes his head", "roof": "A king, who stops at your gate to see if there's a ladder out", "door": "A king, who can't stop looking at his empty hands"}.get(fw_did(0), "A king with his hands empty")
	var b: String = {"leave": "A captain, with forty-one behind her, all out of step", "first": "A captain, out in front for once, with forty-one hurrying to keep up", "crew": "A captain, and a lad beside her who stops dead at the first field he comes to"}.get(fw_did(1), "A captain, and a whole ship's company behind her")
	var c: String = {"plant": "A woman, who bends down at your door and says something to a flower", "keep": "A woman with one hand shut, who won't tell anybody what's in it, and is very pleased about it", "right": "A woman, who taps Ashe on the sleeve as she goes by, and gives him a marigold"}.get(fw_did(2), "A woman who stops to look at the turnips")
	var d: String = {"feel": "And an old smith, walking a bit to one side, as if there's somebody next to him", "warm": "And an old smith, who holds his hand to every lamp he passes, to see that it's warm", "tongs": "And an old smith, who nods to Brann, the way you do when you've given something back"}.get(fw_did(3), "And an old smith, with nothing to carry")
	return ["They come up the Cinder Stair in no hurry. %s. %s." % [a, b], "%s. %s." % [c, d]]

# ---- lending a hand: three jobs, with somebody talking to you while you do them. It takes two hours, and the wait's over
var hand := {}
func story_talk(id: String) -> void:
	var so: Dictionary = St.npc_option(id)
	if not so.is_empty() and St.stage(String(so.id)).has("hand") and String(St.stage(String(so.id)).do) == "wait":
		if float(G.s.time) > 21.0 or G.s.en < 10.0: toast("Not now. Come back in the daylight, with a bit of energy in you.", 2.5); return
		hand = {"id": String(so.id), "k": 0, "h": St.stage(String(so.id)).hand}; hand_next(); return
	super(id)
func garrick_talk() -> void:
	if St.npc_option("garrick").is_empty(): super()
	else: story_talk("garrick")
func hand_next() -> void:
	if int(hand.k) < 3: tell([hand.h.say[int(hand.k)]], hand_go); return
	var id: String = String(hand.id); G.s.time = minf(float(G.s.time) + 2.0, 25.5); G.spend(8.0); G.add_friend(String(hand.h.npc) if G.NPCS.has(String(hand.h.npc)) else String(St.STORIES[id].who), 10)
	St.rec(id)["t0"] = int(G.s.day) - int(St.stage(id).days); var out: Array = St.refresh(); G.save(); Sfx.play("levelup", -3.0)
	tell([["", String(hand.h.fin)]], func(): if not out.is_empty(): toast(String(out[0]), 5.0))
	hand = {}
# what each job sounds like when you get it right (v4.5: they all used to be a pick on a rock, the oak included)
const JOB_SAYS := {"SPLIT THE OAK": "chop", "CAULKING THE SEAMS": "knock", "DRIVING THE PEGS": "knock", "HOLDING THE POST": "knock", "CUTTING THE LETTERS": "rock", "SETTING THE STONES": "rock", "FINDING THE NOTE": "anvil",
	"HAULING THE LINES": "creak", "ON THE PULLEY": "creak", "ON THE ROPES": "creak", "PLAITING THE ROPE": "creak", "PASSING UP THE GLASS": "glass", "SAWING THE RAILS": "saw", "TREADING THE CLAY": "step_wet"}
func hand_go() -> void:
	fs = {"fair": true, "ev": "hand", "phase": "reel", "t": 0.0, "need": 1, "got": 0, "round": 0, "cur": 0.0, "zone": rng.randf_range(0.25, 0.75), "zw": 0.30, "fish": "", "sea": false}
	mode = "fish"
func fair_press() -> void:
	if String(fs.get("ev", "")) != "hand": super(); return
	if absf(float(fs.cur) - float(fs.zone)) <= float(fs.zw) * 0.5:
		fs = {}; mode = "play"; Sfx.play(String(JOB_SAYS.get(String(hand.h.do).to_upper(), "knock")), -2.0); hand["k"] = int(hand.k) + 1; hand_next()
	else: Sfx.play("cancel"); fs.zone = rng.randf_range(0.2, 0.8); fs.t = 0.0; fs.zw = minf(0.5, float(fs.zw) + 0.05)
func fish_end(msg: String = "") -> void:
	if String(fs.get("ev", "")) != "hand": super("You leave it there." if fs.get("fair", false) else msg); return
	fs = {}; hand = {}; mode = "play"; toast("Another time, then.", 1.8)
func draw_fishing(o: Vector2, f: Font) -> void:
	if String(fs.get("ev", "")) == "hand": draw_timing(o, f, String(hand.h.do), "press Interact in the gold", Color("f0c060"), int(hand.k), 3); return
	super(o, f)

# ---- the Quiet Hearth: what happens when the right supper's put down in front of the right person
const C2_SAY := {
	"marta": [["Marta Reed", "You've put nutmeg in."], ["", "She sits down on a flour sack. She doesn't usually sit down."], ["Marta Reed", "Mum never wrote it down. I've tried it every way there is. I've been telling people it was the oven."],
		["Marta Reed", "It was the NUTMEG."], ["", "She cuts two slices. She puts one down opposite, at nobody. Then she looks at it for a bit, and pushes it over to you."]],
	"wick": [["Wick", "Put it down there, I'll have it in a minute, I've just got to..."], ["", "You stay where you are."], ["Wick", "...I tell people this. Three meals. I've got a leaflet."],
		["", "He starts it standing up. Halfway down the bowl, he pulls the chair out with his foot."], ["Wick", "It's hot. I'd forgotten it's meant to be hot."]],
	"tolly": [["Tolly the Diver", "There's a bone in this."], ["Tolly the Diver", "No. Leave it. There's meant to be. He used to line his up along the edge of the bowl. He'd say, that's how many I beat."],
		["", "By the time he's done there are four along the edge of the bowl. He doesn't move them."], ["Tolly the Diver", "I've another bowl. If you're ever passing about this time."]],
	"brann": [["", "The hammer doesn't stop. You put the plate down on the anvil."], ["", "The hammer stops."], ["Brann the Smith", "My dad had his in here. Every night. He said the forge kept it warm."],
		["", "He eats all of it, standing up. He looks at the place on the bench where somebody small might have sat."], ["Brann the Smith", "It was a cold walk home. He could've had it at home. ...He just liked the company."]],
	"ashe": [["Elder Ashe", "Who's died?"], ["Elder Ashe", "Nobody? It's just a tart?"], ["", "He turns the plate round until it's the right way up. You hadn't known there was one."],
		["Elder Ashe", "She used to make these. Thornmother. You'd get your hand slapped if you went for the middle berry."], ["", "He eats round it. He puts the spoon down. He has a look over his shoulder, and then he has the middle berry."]]}
func npc_give(id: String, item: String) -> void:
	var had: bool = G.flag_get("c2_" + id)
	super(id, item)
	if not had and C2_SAY.has(id) and G.flag_get("c2_" + id): tell(C2_SAY[id])

# ---- the circles ask for the same thing four ways: Ember in order, Tide backwards, Gale without stopping, Stone by standing still
const PUZ_ASK := ["Watch the stones. Then step on them in the same order.", "The tide goes out the way it came in. Watch, then step on them backwards.",
	"Watch, then step on them in order, and don't stop. The wind won't wait.", "Watch, then stand on each one in order until it takes your weight."]
const GALE_T := 3.0        # seconds from one stone to the next
const STONE_T := 1.1       # and how long you stand
func start_puzzle(i: int) -> void:
	var n := pil_n(i); var order: Array = range(n); order.shuffle()
	puzzle = {"i": i, "c": CIRCLES[i], "n": n, "order": order, "phase": "show", "t": 0.0, "ok": 0, "on": -1, "lit": -1, "wait": 0.0, "gap": 0.0, "hold": 0.0}
	toast(PUZ_ASK[i], 4.0)

func puzzle_want() -> int:      # the stone it wants next
	return int(puzzle.order[int(puzzle.n) - 1 - int(puzzle.ok)] if int(puzzle.i) == 1 else puzzle.order[int(puzzle.ok)])

func puzzle_miss(why: String) -> void:
	toast(why + " Watch again.", 2.2); Sfx.play("cancel", -6.0)
	puzzle.phase = "show"; puzzle.t = -0.8; puzzle.lit = -1; puzzle.ok = 0

func puzzle_tick(dt: float) -> void:
	var pz := puzzle; var n: int = pz.n; var i: int = pz.i
	pz.t += dt
	if P.pos.distance_to(pz.c) > 300.0: puzzle = {}; toast("The circle goes quiet."); return
	if pz.phase == "show":
		var step := int(pz.t / 0.8)
		pz.lit = pz.order[step] if (pz.t >= 0.0 and step < n and fmod(pz.t, 0.8) < 0.55) else -1
		if pz.t > n * 0.8 + 0.4:
			pz.phase = "input"; pz.ok = 0; pz.lit = -1; pz.on = -1; pz.gap = 0.0; pz.hold = 0.0
			toast(["Your turn.", "Your turn. Backwards.", "Your turn. Keep moving.", "Your turn. Stand still on each."][i], 1.4)
		return
	if pz.phase != "input": return
	var on := -1
	for k in n:
		if P.pos.distance_to(pillar_pos(pz.c, k, n)) < 30.0: on = k
	pz.gap = float(pz.gap) + dt
	if i == 2 and int(pz.ok) > 0 and float(pz.gap) > GALE_T: puzzle_miss("The wind's dropped."); return
	var judge := false
	if on != pz.on: pz.on = on; pz.hold = 0.0; judge = on >= 0 and i != 3
	elif i == 3 and on >= 0 and float(pz.hold) < STONE_T:
		pz.hold = float(pz.hold) + dt; judge = float(pz.hold) >= STONE_T
		if not judge and float(pz.hold) > 0.25: pz.lit = on if fmod(float(pz.hold), 0.26) < 0.15 else -1; pz.wait = 0.05
	if judge:
		if on != puzzle_want(): puzzle_miss("Wrong stone."); return
		pz.ok = int(pz.ok) + 1; pz.lit = on; pz.wait = 0.4; pz.gap = 0.0; Sfx.play("accept", -4.0)
		if int(pz.ok) >= n: puzzle = {}; awaken(i); return
	pz.wait -= dt
	if pz.wait <= 0.0: pz.lit = -1
