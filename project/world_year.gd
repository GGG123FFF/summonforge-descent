extends "res://world_fest.gd"
# v4.1: the back half of the year. Spring and summer were full, then from about day 30 it was leftovers.
#   the wood        autumn, St "wood": an oak comes down. Split it with whoever turns up. It's seven loads and there are nine stoves, so
#                   two people have to move in with somebody, and you say who. They live there all winter (`lodge`)
#   the tales       winter, St "tales": a story a night by the fire at the Last Lamp. The last one's yours, made of what you've done
#   the white night winter, from the 8th: Pip hasn't come back down. Lamp to lamp up the pass in a whiteout, towards the barking
# What's kept: s.oak_n (loads split), s.wood [[who moved, whose house] x2], s.tale_n, s.tale_day, s.tale_own [ids], flags wn_done / wn_lost / tales_done

# a menu that has to be answered: backing out of it puts it up again
var yr_ask := Callable()
func ask(title: String, its: Array, cb: Callable) -> void:
	yr_ask = func(): ask(title, its, cb)
	open_menu(title, its, func(c): yr_ask = Callable(); cb.call(String(c)); return false)
	if its.size() <= 4: asking = "fest"; quiet = its.size() <= 3
	else: menu_dy = 0.0

func nm(id: String) -> String: return String(G.NPCS[id].n)
func short(id: String) -> String: return id.capitalize()

# ================================================================ the wood
const OAK := Vector2(2960, 2420)
const OAK_LOADS := 7
const OAK_HAND := [
	{"do": "Split the oak", "say": [["Brann the Smith", "You take that end. It wants to come apart. Everything does, if you find where."], ["Brann the Smith", "There. Hear that? That's it telling you."], ["Brann the Smith", "Again. Don't look at the axe. Look at where you want it to be."]], "fin": "Two loads. Brann's stacked his bark side up. He looks at yours, and turns one of them over."},
	{"do": "Split the oak", "say": [["Bree the Stablekeeper", "I've brought the goat. She's not helping. She's just interested."], ["Bree the Stablekeeper", "There's a beetle in this one. Hang on. Hang on, I'm moving him."], ["Bree the Stablekeeper", "He's fine! He's got a different log. Go on."]], "fin": "Two more. The goat's eaten the label off the axe."},
	{"do": "Split the oak", "say": [["Tolly the Diver", "I'm no good at this. If it was under forty feet of water I'd be marvellous."], ["Tolly the Diver", "I used to swing on this branch. This one here. That's my bit of rope."], ["Tolly the Diver", "Go on, then. It'd sooner be warm than lie there."]], "fin": "Two more. Tolly's kept the bit with the rope on."},
	{"do": "Split the oak", "say": [["Guildmaster Pip", "Have I missed it? I've brought gloves. I've brought ALL the gloves."], ["Guildmaster Pip", "I counted the rings. A hundred and eighty. I had to start again twice, because people kept being nice to me."], ["Guildmaster Pip", "Last one. Nobody say anything meaningful, or I'll go."]], "fin": "And one. That's all of it. What's left is a stump, and a lot more sky than there was."}]

func wood_flag(k: String) -> bool: return String(St.stage("wood").get("flag", "")) == k
func oak_down() -> bool: return St.status("wood") == "active"
func oak_n() -> int: return int(G.s.get("oak_n", 0))
func lodge(id: String) -> String:      # whose house they're wintering in
	if G.season() != 3: return ""
	for p in G.s.get("wood", []): if String(p[0]) == id: return String(p[1])
	return ""
func lodgers(id: String) -> Array: return G.HOMES.keys().filter(func(k): return lodge(k) == id)

func npc_home(id: String) -> String: var l := lodge(id); return super(l if l != "" else id)
func host_in(id: String) -> bool: return lodge(id) == "" and super(id)
func npc_whereabouts(id: String) -> String: return "At %s's, for the winter" % short(lodge(id)) if lodge(id) != "" and npc_at(id) == "home" else super(id)

var guest_spot := {}
func guest_at(hid: String) -> Vector2:      # somewhere to stand in a room that was only ever laid out for one
	if guest_spot.has(hid): return guest_spot[hid]
	var hr: Dictionary = HOME_ROOMS[hid]; var best: Vector2 = Vector2(hr.host) + Vector2(-80, 40)
	for r in [96.0, 120.0, 150.0, 180.0]:
		for k in 12:
			var q: Vector2 = Vector2(hr.host) + Vector2.from_angle(float(k) * TAU / 12.0) * r
			if q.y < 400.0 or q.y > 552.0 or room_blocked(q) or room_blocked(q + Vector2(0, 26)) or q.distance_to(hr.keep) < 84.0 or q.distance_to(hr.day) < 84.0 or absf(q.x - 640.0) < 60.0: continue
			guest_spot[hid] = q; return q
	return best

func hand_next() -> void:
	if String(hand.get("id", "")) != "oak": super(); return
	if int(hand.k) < 3: tell([hand.h.say[int(hand.k)]], hand_go); return
	var fin: String = String(hand.h.fin); hand = {}
	G.s.time = minf(float(G.s.time) + 1.0, 25.5); G.spend(8.0); G.s["oak_n"] = mini(OAK_LOADS, oak_n() + 2); Sfx.play("chop"); Sfx.soon("success", 0.3)
	if oak_n() >= OAK_LOADS: G.set_flag("oak_split")
	var out: Array = St.refresh(); G.save(); _build_solids()
	tell([["", fin]], func(): toast(String(out[0]) if not out.is_empty() else "%d loads of %d." % [oak_n(), OAK_LOADS], 4.0))

func job_axe() -> bool: return String(hand.get("id", "")) == "oak"
func oak_go() -> void:
	if float(G.s.en) < 10.0: toast("You haven't got it in you. The oak's not going anywhere.", 2.4); return
	hand = {"id": "oak", "k": 0, "h": OAK_HAND[mini(3, oak_n() / 2)]}; hand_next()

# what each of them's like to live with, and what each of them's like to be lived with
const HABIT := {"tolly": "He leaves his boots in the bath. I said, that's not where boots go. He said, it's where WET boots go.", "fenn": "He labels things. I've a kettle that says KETTLE, POSSIBLY TWO KINGS AGO.", "marta": "She counts in her sleep. Last night we got as far as nine hundred and six.",
	"bree": "There's a lamb. I said one lamb. There's a hen as well, and nobody'll tell me about the hen.", "wren": "She's up at four to tell the bees what sort of day it is. She tells me as well.", "brann": "He's mended everything. I hadn't got anything broken. He's mended it anyway.",
	"odo": "He snores like something coming in to dock.", "wick": "There's things drying on every chair. I've sat on a poultice.", "pip": "It's like living with a very friendly committee."}
const HOSTS := {"tolly": "It's damp. It's lovely and it's damp.", "fenn": "I'm not allowed to touch the left side of the room.", "marta": "I've had four suppers. It's Tuesday.", "bree": "I've not slept on my own once. It's mostly cats.", "wren": "It smells of honey and nobody shouts. I might never go home.",
	"brann": "He gets the fire so hot you have to go and stand outside.", "odo": "He says goodnight to a photograph, and then he says goodnight to me.", "wick": "Everything in the kitchen's medicine. I had soup and it cured something.", "pip": "The dog has the bed. We've both got a chair."}
# the pairs that were waiting to happen. Either way round
const GOOD := {
	"odo|wick": [["Wick", "He shouts at the kettle. I like it. I'm usually the one who's nervous, and next to that kettle I'm really quite calm."], ["Odo the Harbour Master", "He gets up in the night to see I'm still breathing. Pretends he's after water. I've left a cup out for him."]],
	"fenn|pip": [["Fenn", "Pip asks me questions. All evening. One after another. Nobody has ever... I've had to look some of them UP."], ["Guildmaster Pip", "Did you know there's a wrong way to dust a coin? I do. I know nine wrong ways. It's the best winter of my life."]],
	"bree|wren": [["Wren the Beekeeper", "The lamb's asleep against the hive wall. She says it hums. It does hum. I'd stopped hearing it."], ["Bree the Stablekeeper", "We don't really talk? We sort of just sit there and look after things. It's the BEST."]],
	"brann|tolly": [["Brann the Smith", "He talks. I hit things. It works out."], ["Tolly the Diver", "I told him all of them. Every fish. He put his hammer down for the goldfin. He never puts it down."]],
	"marta|wick": [["Marta Reed", "He does the washing up. I found him doing it at midnight, so I wouldn't catch him at it."], ["Wick", "She's got a ledger. It's on the shelf. I haven't looked in it. I've looked AT it."]]}
func pair_key(a: String, b: String) -> String: var l := [a, b]; l.sort(); return "|".join(l)
func pair_good(a: String, b: String) -> bool: return GOOD.has(pair_key(a, b))
func pair_say(id: String, a: String, b: String) -> String:      # what `id` makes of it. a moved in with b
	if pair_good(a, b):
		for r in GOOD[pair_key(a, b)]: if String(r[0]).begins_with(short(id)) or nm(id).begins_with(String(r[0])): return String(r[1])
	return String(HOSTS[b]) if id == a else String(HABIT[a])

var wd_p: Array = []
func wood_meet() -> void:
	travel(func():
		fe_ring(OAK + Vector2(-20, 86), 176.0, 84.0); P.pos = OAK + Vector2(-20, 104); P.face = Vector2.UP; P.moving = false; cam_pos = P.pos; cam.position = cam_for(P.pos); wd_p = []
		run_cs(sayl([["Brann the Smith", "Seven loads. I've counted it twice."], ["Marta Reed", "And nine stoves."], ["", "Nobody looks at anybody. Somebody's kicking a bit of bark about."], ["Tolly the Diver", "I don't need much. I'm mostly damp anyway, it doesn't take."],
			["Odo the Harbour Master", "Wick's chimney smokes. I'm only saying. I can see it from the pier."], ["Wick", "Your roof faces the SEA, Odo. I'm only saying. I worry about it. At night. In detail."], ["Bree the Stablekeeper", "I've already got a lamb in. Is that... does a lamb count as a stove?"], ["Wren the Beekeeper", "I'd not mind a lamb."],
			["Guildmaster Pip", "Does anybody know what Fenn does of an evening? I've got SO many questions for Fenn."], ["Fenn", "It's very quiet, my house. I've always told people I prefer that."], ["Elder Ashe", "I'm over the healer's, I'm warm as toast, so I'll say it. Two of you'll have to share. And you'll none of you offer, because you're all too polite, and then you'll freeze."], ["", "They're all looking at you."]]))
		cs_on_done = func(): wood_who(), "iris", false)
func wood_who() -> void:
	var its: Array = []
	for k in G.HOMES: if not wd_p.any(func(p): return k in p): its.append({"label": nm(k), "id": k})
	ask("Who'll move in with somebody?" if wd_p.is_empty() else "And who else?", its, func(a): wood_with(a))
func wood_with(a: String) -> void:
	var its: Array = []
	for k in G.HOMES: if k != a and not wd_p.any(func(p): return k in p): its.append({"label": nm(k), "id": k})
	ask("%s could stop with..." % short(a), its, func(b): wood_pair(a, b))
func wood_pair(a: String, b: String) -> void:
	wd_p.append([a, b]); var rows: Array = [["", "You say it. %s and %s look at each other." % [short(a), short(b)]]]
	if pair_good(a, b): rows += [[nm(b), "Oh. Well. I suppose there's room."], ["", "It's said a bit too fast. %s's already gone to get a bag." % short(a)]]
	else: rows += [[nm(b), "Right. Yes. Well, it's only a winter."], [nm(a), "I don't take up much space. Do I?"], ["", "Nobody says anything to that, for slightly too long."]]
	tell(rows, wood_who if wd_p.size() < 2 else wood_done)
func wood_done() -> void:
	G.s["wood"] = wd_p.duplicate(true); G.set_flag("wood_shared"); guest_spot = {}
	for p in wd_p: for id in p: G.add_friend(id, 15 if pair_good(p[0], p[1]) else 6)
	cs_on_done = func(): travel(func():
		stage_clear(); fade_to = 0.0; _build_solids()
		for t in St.refresh(): toast(String(t), 5.0)
		G.save(), "iris", false)
	run_cs(sayl([["Brann the Smith", "That's that, then. Everybody take an armful."], ["", "Nobody goes. They stand about in the last of the light, holding wood."], ["Elder Ashe", "Fifty years ago there were thirty-one stoves in this town, and nobody'd have thought of it."], ["Elder Ashe", "I'm not saying it's better. I'm saying I'd never have thought of it."]]) + [{"t": "wait", "d": 0.6}])

# ================================================================ a story a night
const TELLERS := ["tolly", "marta", "fenn", "bree", "brann", "wren", "odo", "wick", "pip", "ashe"]
const TALES := {
	"tolly": [["Tolly the Diver", "So there's this goldfin."], ["", "Everybody groans. Tolly waits for it to be over. He's enjoying it."], ["Tolly the Diver", "I'd had him on the line three times that week. The fourth time, he comes up to the top, all on his own, and he looks at me. And I leaned over to look back."],
		["Tolly the Diver", "And I fell in."], ["Tolly the Diver", "And I'm down there, with my hat on, and he swims round me. Once. Slowly. Like somebody buying a horse."], ["", "It's quiet for a second. Then Brann laughs. Nobody in the room's heard it before. It's very high."]],
	"marta": [["Marta Reed", "My first year here I lost the lot. I cried in a bucket, I'll not go into it. And the next morning there's a sack of turnips on my step."], ["Marta Reed", "No note. Good ones. Somebody'd WASHED them."], ["Marta Reed", "Twenty years, I've been asking. I've asked everybody in this room."],
		["", "Everybody shakes their head. Odo's looking at the fire very hard."], ["Marta Reed", "I was only going to say, whoever it was. I gave the third one away. You'd want to know that."], ["Odo the Harbour Master", "It's hot in here. Is it hot in here?"]],
	"fenn": [["Fenn", "It was a button."], ["", "He stops, as if that might be the whole story. Nell puts another log on."], ["Fenn", "The first thing I ever found. Brass, with an anchor. I was going to throw it back. And I thought, somebody's done this up. Every morning. With cold hands. And one day they looked down and it wasn't there."],
		["Fenn", "They'd have been annoyed. All day. And then they'd have forgotten, and then they'd have died, and it would never have mattered to anybody again. Unless I put it in a case."], ["Fenn", "So I put it in a case."], ["", "Tolly's looking down at his own coat. He does all the buttons up, one at a time."]],
	"bree": [["Bree the Stablekeeper", "You know the old grey one? She was tied to the gate, in the rain. You know that bit. I don't tell people the next bit."], ["Bree the Stablekeeper", "They came back! The next day! They stood in the lane and they said, we didn't know what else to do. There was a little girl."],
		["Bree the Stablekeeper", "So I said she could visit. She came every Sunday. She came for eleven years, and then she got married, and she came on the Sunday after THAT."], ["Bree the Stablekeeper", "I was so angry with them. The night before. I'd got a whole speech."], ["", "Something moves about in her coat, and settles."], ["Bree the Stablekeeper", "I've never used it. It was a really good speech."]],
	"brann": [["Brann the Smith", "My brother."], ["", "You can hear the fire. He's never started a sentence with that before, not in here."], ["Brann the Smith", "He was on the rope when it cracked. You know that. He left when he was thirty. Said he couldn't live anywhere he could hear it not ringing."],
		["Brann the Smith", "He's down the coast. He makes bells. Little ones. For cats, and shop doors. He sends me one every winter, and I've never once written to say it got here."], ["Brann the Smith", "I've got nineteen."], ["", "He gets something out of his apron. It's about as big as a cherry. He rings it, very carefully, with one finger."], ["Brann the Smith", "It's a good tone. I should tell him that."]],
	"wren": [["Wren the Beekeeper", "You have to tell the bees. If somebody dies. You go and knock on the hive and you tell them, or they'll leave. Everybody knows that."], ["Wren the Beekeeper", "The night the circles went out, my grandmother went up the hill with a list. She stood there and told them. All the names. It took till it was light."],
		["Wren the Beekeeper", "And they left anyway. She thought she'd done it wrong."], ["Wren the Beekeeper", "I found them again this year. That line. In a wall, up on the ridge. So I went and told them it was over. I told them who'd come home."], ["Wren the Beekeeper", "It didn't take long. It was only the one name."], ["", "She doesn't look at you when she says it. Everybody else does."]],
	"odo": [["Odo the Harbour Master", "How I met my wife. She hired the boat."], ["Odo the Harbour Master", "I said, where to? She said, just out. So I took her out. I said, and now? She said, this'll do. And she got a sandwich out."], ["Odo the Harbour Master", "Every Thursday for a year. Same place. Same sandwich. She paid the full fare every time, and I never said a word, because I thought, if I say something, she'll notice she's doing it."],
		["Odo the Harbour Master", "And one Thursday she'd brought two."], ["", "He has a bit of trouble with his pipe. He hasn't got a pipe."], ["Odo the Harbour Master", "Cheese and pickle. That's all it is. That's the whole story."]],
	"wick": [["Wick", "I've got a confession. It's a money one. I've never paid Marta for anything. Not since the fever year. I hadn't got it, and then I had got it, and by then it was AWKWARD."], ["", "He's brought a notebook. It's got string round it."], ["Wick", "So I wrote it all down. Every egg. It's four hundred and nineteen gold."],
		["Marta Reed", "Four hundred and twelve."], ["", "Marta's got her ledger under her chair. She's had it there all night."], ["Wick", "You forgot the string."], ["", "Nobody can say anything for a bit. Then Marta gets up, and gets a pencil, and puts it down. One string. Seven gold."]],
	"pip": [["Guildmaster Pip", "When you go down the Descent, you sign out. And when you come back you sign in. And at the end of the day I read down it. That's the job. The rest is only talking."], ["Guildmaster Pip", "I had one once that never signed in. I stood at the top for two days. I'd got the letter written."],
		["Guildmaster Pip", "And up the stairs comes a dog."], ["Guildmaster Pip", "Not his. Nobody's. It'd just been down there. It had his hat. And about ten minutes behind it, very slowly, holding on to the wall, there's him."], ["Guildmaster Pip", "He retired. He does hedges. She stayed."], ["", "The dog's asleep on Pip's feet. She thumps the floor, once, without waking up."], ["Guildmaster Pip", "I signed her in and all. It says DOG. Under \"reason for visit\", it says \"working\"."]],
	"ashe": [["Elder Ashe", "You'll be wanting to know about that lamp."], ["", "It's over the fire, on its hook. THE LAST ONE THEY FOUND."], ["Elder Ashe", "After the Calling we went down for them. Every day for a month. We brought up what there was to bring. And that was the last thing. It was still warm."], ["Elder Ashe", "So somebody'd been carrying it. Somebody'd still been going, right up till we got there. And we never found out who."],
		["Elder Ashe", "I used to tell this one every winter. I stopped. It hasn't got an end. You can't keep sending people home with that."], ["", "He turns round in his chair."], ["Elder Ashe", "So tomorrow you can do it. I'll sit here, and you sit there, and you can tell me what was at the bottom."]]}
# your own: [when it's true, what you'd call it, what you say, who chips in, what they say]
func own_tales() -> Array:
	var t: Array = []
	var add := func(ok: bool, id: String, label: String, you: String, who: String, back: String): if ok: t.append({"id": id, "label": label, "you": you, "who": who, "back": back})
	add.call(int(G.s.bosses) >= 1 and G.s.has("fw"), "guard", "The one who'd been waiting down there", "You tell them about Aldric. You do the voice. You do what he said, and you do what you said, and you don't make either of them any better.", "ashe", "He always did stand like that. All his weight on the one leg. ...You couldn't have known that.")
	add.call(int(G.s.descent_best) >= 20 or G.flag_get("ending"), "bottom", "What was at the bottom", "You tell them about the last floor. It takes a while. There's a bit where you have to stop, and nobody minds.", "ashe", "So that's who was carrying it.")
	add.call(G.flag_get("bell_home"), "bell", "The bell in the river", "You tell them about lying on the bank in the dark with your hand in the water, and something humming back.", "brann", "It pulled on THREE. I've thought about it a lot. It pulled on three.")
	add.call(G.flag_get("fen_house"), "fen", "Walking with a light", "You tell them how slowly you had to go. You get up and do it, across the floor, holding a spoon.", "odo", "That's him. That's exactly how he walked.")
	add.call(G.flag_get("hart_done"), "hart", "The white hart", "You tell them you stood still. That's nearly all there is to it. You stood still for a really long time.", "bree", "Did he look at you? He LOOKED at you. I can't. I've got to go outside for a minute.")
	add.call(G.flag_get("wn_done"), "white", "The night of the snow", "You tell them about going from lamp to lamp. Pip keeps putting bits in.", "pip", "I wasn't lost! I was looking! There's a DIFFERENCE!")
	add.call(int(G.s.bosses) >= 1 and G.married(), "wed", "The day it rained rice", "You tell them about the wedding. They were all there. They want it again anyway.", "marta", "I cried off my good eye.")
	add.call(G.stat("stories") >= 1, "hen", "The day everything went wrong before breakfast", "You tell them about the gate, and the hen, and the bucket. It's not a big story. It's got a bucket in it.", "tolly", "See, THAT'S a story. Nobody learns a thing.")
	add.call(true, "farm", "The day you got here", "You tell them about the first morning. The weeds were up to your waist. There was a hoe with no handle. You sat on the step and thought, I'll give it a week.", "marta", "I gave it four days. I'd a bet on with Brann.")
	add.call(true, "turnip", "The first turnip", "You tell them about the first turnip. It wasn't much of a turnip. You'd never made anything before that somebody else could eat.", "wick", "I had some of that turnip. I'm not being nice. I remember it.")
	add.call(true, "quiet", "How quiet it was", "You tell them it was so quiet, those first nights, that you left the tap dripping for company.", "wren", "You should have said. We'd have come and made a noise.")
	return t

var tl := ""         # who's telling one
var tl_say: Array = []
func tale_now() -> String:      # whose turn it is tonight, "you", or ""
	if St.status("tales") != "active" or St.stage_i("tales") != 1 or G.season() != 3 or float(G.s.time) < 18.0 or G.fest_key() != "" or int(G.s.get("tale_day", -1)) == int(G.s.day): return ""
	var n: int = int(G.s.get("tale_n", 0)); return String(TELLERS[n]) if n < TELLERS.size() else "you"

func tale_go() -> void:
	var who := tale_now()
	if who == "": return
	P.pos = Vector2(706, 408); P.face = Vector2.RIGHT; tl = who; npc_bub.clear()
	if who != "you": tell(TALES[who], tale_end); return
	tl_say = []; tell([["", "Nobody says it's your turn. Nell's turned the lamps down, and somebody's moved the good chair."], ["", "Ashe has shut his eyes. He isn't asleep."]], tale_ask)
func tale_ask() -> void:
	var left: Array = own_tales().filter(func(o): return not tl_say.has(o.id)); var its: Array = []
	for o in left.slice(0, 4): its.append({"label": o.label, "id": o.id})
	ask(["Where do you start?", "And then?"][tl_say.size()], its, func(c):
		for o in own_tales(): if String(o.id) == c:
			tl_say.append(c); tell([["", o.you], [nm(o.who), o.back]], tale_ask if tl_say.size() < 2 else tale_close); return)
func tale_close() -> void:
	ask("How does it end?", [{"label": "\"I don't know yet\"", "id": "open"}, {"label": "\"And then I came in here, and it was warm\"", "id": "warm"}, {"label": "\"They came home\"", "id": "home"}], func(c):
		G.s["tale_own"] = tl_say + [c]
		tell([["Elder Ashe", {"open": "No. Good. I'd not have believed you.", "warm": "Ha. Yes. That's a proper end. That's the only one there is.", "home": "Yes. They did, didn't they."}[c]],
			["", "It's a while before anybody moves. Then Nell gets up on a stool and takes the lamp off its hook. She doesn't ask. She gives it a wipe with her apron, and she lights it."], ["Nell", "Well. It's found, isn't it? It's not lost if we know whose it was."], ["", "She hangs it back up."]], tale_end))
func tale_end() -> void:
	var who := tl; tl = ""; G.s["tale_day"] = int(G.s.day); G.s["tale_n"] = int(G.s.get("tale_n", 0)) + 1; G.s.time = minf(float(G.s.time) + 1.0, 25.5); Sfx.play("success", -5.0)
	if who == "you": G.set_flag("tales_done"); for id in G.NPCS: G.add_friend(id, 10)
	else: G.add_friend(who, 12)
	var out: String = St.bump("tales"); G.save()
	toast(out if who == "you" else "%s's friendship +12. %s" % [short(who), "Tomorrow it's %s." % (short(TELLERS[int(G.s.tale_n)]) if int(G.s.tale_n) < TELLERS.size() else "you")], 4.5)

func inn_guests() -> Array:
	if tale_now() == "" and tl == "": return super()
	var out: Array = TELLERS.filter(func(k): return k != (tl if tl != "" else tale_now())); var n: int = int(G.s.day) % out.size()      # it's packed. Who's at the front changes
	var l: Array = []
	for i in INN_SEATS.size(): l.append(out[(n + i * 2) % out.size()])
	return l
func seat_ok() -> bool: return G.flag_get("tales_done") and int(G.s.get("seat_day", -1)) != int(G.s.day)

# ================================================================ the white night
const PIP_AT := Vector2(236, 452)
const WN_WARM := 130.0
var wn := {}
func wn_on() -> bool: return not wn.is_empty() and String(wn.st) in ["go", "back"]
func wn_due() -> bool:
	var h: float = float(G.s.time)
	return G.season() == 3 and G.day_of_season() >= 8 and G.day_of_season() != G.FEST_DAY and not G.flag_get("wn_done") and bool(G.s.get("ch1_done", false)) and h >= 17.0 and h < 22.0 and room in ["", "house"] and not flying and not stage_on and not fe_on()
func wn_start() -> void:
	G.s.wx = 3; Sfx.play("door"); Sfx.soon("storm", 0.4)
	tell([["", "It's been coming down since four. You can't see the gate. And there's somebody at it, banging."], ["Bree the Stablekeeper", "Is Pip with you? Please say Pip's with you."], ["Bree the Stablekeeper", "Went up the pass at dinner time to look for somebody. It's just gone WHITE up there. I got as far as the first lamp, and I could hear the dog, and I couldn't see my HANDS."],
		["Bree the Stablekeeper", "It's her \"over here\" bark. She only does it when it's over here."], ["", "You're already looking for your boots."]], wn_ask)
func wn_ask() -> void:
	ask("You've one hand free. What do you take?", [{"label": "A flask of something hot  (warms you up, once)", "id": "flask"}, {"label": "The big storm lamp  (see further)", "id": "lamp"}, {"label": "A second blanket  (the cold's slower)", "id": "blanket"}], func(c): wn_go(c))
func wn_go(c: String) -> void:
	travel(func():
		mounted = -1; enter_pass_now(); P.pos = PASS_IN + Vector2(0, -56); P.face = Vector2.UP; cam_pos = P.pos; cam.position = cam_for(P.pos); G.s.wx = 3
		wn = {"st": "go", "k": c, "w": 1.0, "sip": c == "flask", "t": 0.0, "bk": 1.5, "band": -1, "h": float(G.s.time), "trail": []}
		toast("Go from lamp to lamp. Stand by one to get warm. Listen for her.", 5.0), "fade", false)
func wn_gust() -> float:      # 0 to 1: it comes in waves, and you can hear it coming
	return smoothstep(0.0, 1.0, clampf(sin(float(wn.t) * TAU / 11.0) * 2.2 - 0.9, 0.0, 1.0))
func wn_near(p: Vector2) -> bool:
	for q in MP_LAMPS: if p.distance_to(q) < WN_WARM: return true
	return p.distance_to(MP_SHRINE) < WN_WARM or p.distance_to(PASS_CAMP) < WN_WARM or p.distance_to(PASS_GUILD) < WN_WARM
func mount_mult() -> float: return super() * (0.82 - 0.24 * wn_gust() if wn_on() else 1.0)

func wn_tick(dt: float) -> void:
	G.s.time = float(wn.h); G.s.wx = 3; wn.t += dt
	var g: float = wn_gust()
	if wn_near(P.pos): wn.w = minf(1.0, float(wn.w) + dt * 0.45)
	else: wn.w = float(wn.w) - dt * (1.0 + g * 1.1) / 34.0 * (0.62 if String(wn.k) == "blanket" else 1.0)
	if float(wn.w) < 0.28 and bool(wn.sip): wn.sip = false; wn.w = 1.0; Sfx.play("eat"); toast("You get the flask out. It's soup. It's Nell's soup. You can feel your ears again.", 3.4)
	if float(wn.w) <= 0.0: wn_end(false); return
	wn.bk = float(wn.bk) - dt
	if String(wn.st) == "go":
		if float(wn.bk) <= 0.0:
			wn.bk = 4.2; var d: float = P.pos.distance_to(PIP_AT); Sfx.play("dog", lerpf(1.0, -22.0, clampf(d / 1500.0, 0.0, 1.0)), 0.0)
			var b: int = 0 if d > 1100.0 else 1 if d > 650.0 else 2 if d > 260.0 else 3
			if b != int(wn.band): wn.band = b; toast(["Barking. It's a long way up.", "Barking, to the %s." % way_to(PIP_AT), "That's her. Just %s of you." % way_to(PIP_AT), "She's heard you. She's gone up an octave."][b], 3.0)
	else:
		if float(wn.bk) <= 0.0: wn.bk = 6.0; Sfx.play("bell", -9.0)
		var tr: Array = wn.trail
		if tr.is_empty() or P.pos.distance_to(tr[-1]) > 8.0: tr.append(P.pos)
		if tr.size() > 24: tr.pop_front()
func way_to(p: Vector2) -> String:
	var s_: String = super(p)
	return s_.replace("north and west", "north-west").replace("north and east", "north-east").replace("south and west", "south-west").replace("south and east", "south-east") if wn_on() else s_

func wn_found() -> void:
	wn.st = "back"; wn.w = 1.0; wn.trail = [PIP_AT, PIP_AT]; wn.bk = 2.0; Sfx.play("dog")
	tell([["", "There's a drift by the spyglass, and a dog standing on it, shouting. The drift says \"Ow.\""], ["Guildmaster Pip", "Oh, good. Oh, I am glad. I've got you down as not back."], ["", "Pip's got the book. It's inside the coat, wrapped in the scarf, and it's the only dry thing on the mountain."],
		["Guildmaster Pip", "One name with no tick. I did the count and I did it again. I thought, well, somebody's got to go and stand up there with a light. So I did, and then the light went out."], ["", "Pip holds the page up. The name's yours."], ["", "You signed out this morning. You came home the other way. You never signed in."], ["Guildmaster Pip", "You can do it now, if you like. I've got a pencil."],
		["", "Down below, a long way off, somebody's started ringing the bell."]], func(): toast("Get everybody to the guild. It's down two flights, on the west side.", 5.0))

func wn_end(ok: bool) -> void:
	var was_back: bool = String(wn.st) == "back"; wn = {}; mode = "play"
	travel(func():
		enter_guild_now(); toast_t = 0.0; P.pos = Vector2(640, 470); G.s.time = 22.5
		G.set_flag("wn_done"); G.add_friend("pip", 40); G.add_friend("bree", 20); npc_init(); npcs["pip"].at = WORK["pip"]; npcs["pip"].goal = WORK["pip"]; npcs["pip"].path = []
		if not ok: G.set_flag("wn_lost"); G.s.en = minf(float(G.s.en), 30.0)
		var rows: Array = [["", "The guild door's open, and there are about nine people in it, all holding lanterns, all shouting at once."], ["Bree the Stablekeeper", "I RANG it! I rang the bell! I've got NO skin on my hands!"]] if ok else [
			["", "You sit down for a minute. It's quite comfortable. It's stopped being cold."], ["", "Then there's a dog standing on your chest."], ["Bree the Stablekeeper", "She went and got you! She went out again on her OWN and she got you! She sat on you till we came!"], ["Guildmaster Pip", ("I turned round and you weren't there. " if was_back else "They found me first. You'd got nearly to the top. ") + "I'm not cross. I'm writing it down, but I'm not cross."]]
		rows += [["", "Somebody puts a blanket round you, and somebody else puts another one on top of that. The dog gets on last."], ["Guildmaster Pip", "Right. Pencil."], ["", "You find your name, and you tick it. Pip looks at it for a bit, and shuts the book."], ["Guildmaster Pip", "That's everybody."]]
		tell(rows, func(): G.save(); toast("Pip +40 friendship, Bree +20.", 4.0)), "fade", false)

func wn_ring(p: Vector2) -> void: draw_circle(p, 3.0, Color(1.0, 0.92, 0.66))
var wn_tex: GradientTexture2D = null
func draw_pass(f: Font) -> void:
	super(f)
	if not wn_on(): return
	var o: Vector2 = cam.position - Vector2(640, 360); var tms := float(Time.get_ticks_msec()); var t: float = tms / 1000.0; var g: float = wn_gust(); var back: bool = String(wn.st) == "back"
	draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.05, 0.08, 0.20, 0.34))
	var pp: Vector2 = PIP_AT; var dp: Vector2 = PIP_AT + Vector2(38, 6)
	if back and wn.trail.size() > 1: pp = wn.trail[maxi(0, wn.trail.size() - 7)]; dp = wn.trail[maxi(0, wn.trail.size() - 13)]
	var mv: bool = back and P.moving
	if not back: draw_set_transform(pp + Vector2(0, 6), 0.0, Vector2(1.0, 0.42)); draw_circle(Vector2.ZERO, 34.0, Color(0.88, 0.92, 1.0)); draw_set_transform(Vector2.ZERO)
	if not back or pp.distance_to(P.pos) > 26.0: Art.person(self, G.npc_sheet("pip"), pp + Vector2(0, 8), (P.pos - pp).normalized(), mv, tms)
	if not back or dp.distance_to(P.pos) > 26.0: Art.animal(self, "pt_dog_beagle", dp + Vector2(0, 0.0 if back else -4.0 * absf(sin(t * 6.0))), (P.pos - dp).normalized(), mv or not back, tms, 1.6)
	if not back: draw_set_transform(pp + Vector2(0, 14), 0.0, Vector2(1.0, 0.34)); draw_circle(Vector2.ZERO, 26.0, Color(0.93, 0.96, 1.0)); draw_set_transform(Vector2.ZERO)
	# prints, as far as they haven't filled in
	if not back:
		var way: Array = [PASS_IN + Vector2(0, -40), Vector2(600, 1420), Vector2(576, 1330), Vector2(576, 1180)]
		for k in way.size() - 1:
			for i in int(Vector2(way[k]).distance_to(way[k + 1]) / 26.0):
				var q: Vector2 = Vector2(way[k]).move_toward(way[k + 1], float(i) * 26.0) + Vector2(5.0 if i % 2 == 0 else -5.0, 0); var fa: float = 0.34 * (1.0 - (float(k) + 0.5) / 3.4)
				draw_rect(Rect2(q, Vector2(5, 7)), Color(0.24, 0.30, 0.48, fa))
	# the white: clear round you, less when it blows
	if wn_tex == null:
		var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.34, 0.72, 1.0]); gr.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.74), Color(1, 1, 1, 0.97)])
		wn_tex = GradientTexture2D.new(); wn_tex.gradient = gr; wn_tex.width = 256; wn_tex.height = 256; wn_tex.fill = GradientTexture2D.FILL_RADIAL; wn_tex.fill_from = Vector2(0.5, 0.5); wn_tex.fill_to = Vector2(1.0, 0.5)
	var col := Color(0.66, 0.73, 0.86); var R: float = lerpf(330.0, 190.0, g) * (1.55 if String(wn.k) == "lamp" else 1.0); var c: Vector2 = P.pos + Vector2(0, -16)
	draw_texture_rect(wn_tex, Rect2(c - Vector2(R, R), Vector2(R, R) * 2.0), false, col)
	var full := Color(col, 0.97); var s := Rect2(o - Vector2(4, 4), Vector2(1288, 728)); var b := Rect2(c - Vector2(R, R), Vector2(R, R) * 2.0)
	draw_rect(Rect2(s.position, Vector2(s.size.x, maxf(0.0, b.position.y - s.position.y))), full); draw_rect(Rect2(Vector2(s.position.x, b.end.y), Vector2(s.size.x, maxf(0.0, s.end.y - b.end.y))), full)
	draw_rect(Rect2(Vector2(s.position.x, b.position.y), Vector2(maxf(0.0, b.position.x - s.position.x), b.size.y)), full); draw_rect(Rect2(Vector2(b.end.x, b.position.y), Vector2(maxf(0.0, s.end.x - b.end.x), b.size.y)), full)
	# a lamp comes through it long before anything else does
	for q in MP_LAMPS + [PASS_GUILD + Vector2(-14, 8), PASS_CAMP + Vector2(-14, 12), MP_SHRINE + Vector2(-14, 12)]:
		var lp: Vector2 = Vector2(q) + Vector2(14, -58); var d: float = lp.distance_to(P.pos)
		if d < 900.0 and Rect2(o, Vector2(1280, 720)).grow(90).has_point(lp): halo(lp, 84.0 + 4.0 * sin(t * 5.0 + lp.x), Color(1.0, 0.78, 0.40), lerpf(0.62, 0.22, clampf(d / 700.0, 0.0, 1.0)) * (1.0 - 0.4 * g)); wn_ring(lp)
	for i in 150:
		var sp: float = 420.0 + 700.0 * hash_f(i, 5) + 700.0 * g; var x: float = o.x + 1340.0 - fposmod(hash_f(i, 2) * 1400.0 + float(wn.t) * sp, 1400.0); var y: float = o.y + fposmod(hash_f(i, 9) * 760.0 + float(wn.t) * 150.0 + sin(t + float(i)) * 12.0, 760.0) - 20.0
		var ln: float = 5.0 + 16.0 * g + 6.0 * hash_f(i, 3); draw_line(Vector2(x, y), Vector2(x + ln, y - ln * 0.24), Color(1, 1, 1, 0.34 + 0.4 * hash_f(i, 7)), 1.5 + hash_f(i, 11))
	var bar := Rect2((P.pos + Vector2(-26, -70)).round(), Vector2(52, 7)); var w: float = clampf(float(wn.w), 0.0, 1.0)
	draw_rect(bar.grow(2), Color(0.05, 0.04, 0.05, 0.85)); draw_rect(Rect2(bar.position, Vector2(bar.size.x * w, bar.size.y)), Color("ffb040") if w > 0.35 else Color("7ab8ff"))

# ================================================================ the hooks
func vx_tick(dt: float) -> void:
	super(dt)
	if mode != "play" or Tr.busy(): return
	if yr_ask.is_valid(): var c := yr_ask; yr_ask = Callable(); c.call(); return
	if wn.is_empty() and not test_mode and wn_due() and shot == "": wn_start()
func play_tick(dt: float) -> void:
	super(dt)
	if wn_on() and mode == "play" and room == "pass" and not Tr.busy(): wn_tick(dt)
	elif wn_on() and mode == "play" and room != "pass" and not Tr.busy(): wn = {}
func night_k() -> float: return 1.0 if wn_on() else super()
func draw_goal_arrow(o: Vector2, f: Font) -> void: if not wn_on(): super(o, f)

func find_target() -> Dictionary:
	if wn_on() and room == "pass":
		if String(wn.st) == "go" and P.pos.distance_to(PIP_AT) < 96.0: return {"id": "yr:pip", "pos": PIP_AT, "r": 96.0, "label": "Pip!"}
		if String(wn.st) == "back" and P.pos.distance_to(PASS_GUILD + Vector2(0, 16)) < 100.0: return {"id": "yr:door", "pos": PASS_GUILD + Vector2(0, 16), "r": 100.0, "label": "Get in, get in"}
		return {}
	return super()
func interact(t: Dictionary) -> void:
	match String(t.get("id", "")):
		"yr:pip": wn_found()
		"yr:door": wn_end(true)
		"yr:oak": oak_go()
		"yr:pile": wood_meet()
		"yr:stump": tell([["", "It was here before the road was. If you count in from the edge, there's one ring that's a lot thinner than the rest. It's about fifty in."]])
		"yr:tale": tale_go()
		"yr:seat":
			G.s["seat_day"] = int(G.s.day); G.s.en = minf(float(G.max_en()), float(G.s.en) + 25.0); Sfx.play("heal"); P.pos = Vector2(706, 408); G.save(); toast("Nobody's in it. Nobody's ever in it, now. They leave it for you. (+25 energy)", 3.4)
		_: super(t)

func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if pp.distance_to(OAK) > 200.0: return
	if wood_flag("oak_split"): list.append({"id": "yr:oak", "pos": OAK + Vector2(-20, 26), "r": 96.0, "label": "Split the oak  (%d of %d loads, 8 energy)" % [oak_n(), OAK_LOADS]})
	elif wood_flag("wood_shared"): list.append({"id": "yr:pile", "pos": OAK + Vector2(0, 26), "r": 90.0, "label": "Call everybody to the woodpile"})
	elif St.status("wood") == "done": list.append({"id": "yr:stump", "pos": OAK + Vector2(0, 10), "r": 52.0, "label": "The stump"})
func vx_room_target(pp: Vector2) -> Dictionary:
	var t: Dictionary = super(pp)
	if room == "inn" and tl == "" and pp.distance_to(Vector2(706, 414)) < 92.0:
		var who := tale_now()
		if who != "": return {"id": "yr:tale", "pos": Vector2(706, 402), "r": 92.0, "label": "Sit down. It's your turn" if who == "you" else "Sit down. It's %s's turn" % short(who)}
		if seat_ok(): return {"id": "yr:seat", "pos": Vector2(706, 402), "r": 92.0, "label": "Your chair"}
	var hid := home_id(room)
	if hid != "":
		for g in lodgers(hid): if npc_at(g) == "home" and pp.distance_to(guest_at(hid)) < 62.0 and (t.is_empty() or pp.distance_to(guest_at(hid)) < pp.distance_to(t.pos)): return {"id": "npc:" + String(g), "pos": guest_at(hid), "r": 62.0, "label": "Talk to %s" % nm(g)}
	return t
func vx_scene_enter(r: String) -> void:
	super(r)
	var hid := home_id(r)
	if hid != "" and lodge(hid) != "" and mode == "play": toast("There's a sheet over the chair, and a note: GONE TO %s'S. BACK WHEN IT THAWS." % short(lodge(hid)).to_upper(), 3.6)
func npc_talk(id: String) -> void:
	for p in G.s.get("wood", []):
		if G.season() == 3 and id in p and not G.flag_get("lodged_" + id):
			G.set_flag("lodged_" + id); G.add_friend(id, 5); G.save(); tell([[nm(id), pair_say(id, String(p[0]), String(p[1]))]]); return
	super(id)

func _build_solids() -> void:
	super()
	if oak_down() and oak_n() < OAK_LOADS: solids.append(Rect2(OAK + Vector2(-118, -26), Vector2(196, 30)))
	elif St.status("wood") in ["active", "done"]: solids.append(Rect2(OAK + Vector2(-18, -12), Vector2(36, 14)))

func draw_wood(at: Vector2, n: int, sc: float) -> void:      # a stack: rows of ends, one shorter each time
	var row := 4; var y := 0.0; var k := 0
	draw_set_transform(at + Vector2(0, 2), 0.0, Vector2(1.0, 0.2)); draw_circle(Vector2.ZERO, 30.0 * sc, Color(0, 0, 0, 0.22)); draw_set_transform(Vector2.ZERO)
	while k < n and row > 0:
		for i in row:
			if k >= n: break
			var c: Vector2 = at + Vector2((float(i) - float(row - 1) * 0.5) * 12.0, y - 6.0) * sc; k += 1
			draw_circle(c, 6.6 * sc, Color("2c1c14")); draw_circle(c, 5.4 * sc, Color("6b4428")); draw_circle(c, 4.2 * sc, Color("d9a566")); draw_arc(c, 2.2 * sc, 0, TAU, 10, Color("a8743c"), 1.0)
		y -= 10.0; row -= 1

func vx_world_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	var big := vis.grow(200.0)
	if big.has_point(OAK) and St.status("wood") in ["active", "done"]: ds.append({"y": OAK.y, "k": "vx", "w": "yr_oak"})
	if not G.s.get("wood", []).is_empty() and G.season() in [2, 3]:
		for id in HOME_DOORS: if vis.grow(80).has_point(HOME_DOORS[id]) and not G.s.wood.any(func(p): return String(p[0]) == id): ds.append({"y": HOME_DOORS[id].y + 4.0, "k": "vx", "w": "yr_pile", "p": Vector2(HOME_DOORS[id]) + Vector2(52, 4), "n": 10 - (int(G.s.day) * 3 + int(HOME_DOORS[id].x)) % 3 - (3 if G.season() == 3 and G.day_of_season() > 7 else 0)})
func vx_room_ds(ds: Array) -> void:
	super(ds)
	var hid := home_id(room)
	if hid != "": for g in lodgers(hid): if npc_at(g) == "home": ds.append({"y": guest_at(hid).y + 8.0, "k": "vx", "w": "guest", "id": g, "p": guest_at(hid)})
	if room == "inn":
		var who: String = tl if tl != "" else tale_now()
		if who != "" and who != "you": ds.append({"y": 420.0, "k": "vx", "w": "yr_teller", "id": who})
		if who == "you": ds.append({"y": 420.0, "k": "vx", "w": "yr_teller", "id": "ashe"})
		if G.flag_get("tales_done"): ds.append({"y": 330.0, "k": "vx", "w": "yr_lamp"})
func vx_draw_ds(e: Dictionary, f: Font, tms: float) -> void:
	match String(e.get("w", "")):
		"yr_oak":
			var n: int = oak_n()
			if oak_down() and n < OAK_LOADS:
				if n < 4:
					draw_set_transform(OAK + Vector2(-20, 4), 0.0, Vector2(1.0, 0.2)); draw_circle(Vector2.ZERO, 120.0, Color(0, 0, 0, 0.24))
					draw_set_transform(OAK + Vector2(96, -26), -PI * 0.5 + 0.06, Vector2.ONE); Art.piece(self, "a11_oak", Vector2.ZERO, 1.35); draw_set_transform(Vector2.ZERO)
				else: Art.piece(self, "a11_log", OAK + Vector2(-40, 2), 1.7); if n < 6: Art.piece(self, "a11_log", OAK + Vector2(50, -6), 1.3)
			else: Art.piece(self, "a11_stump", OAK, 1.5)
			if oak_down() and n > 0: draw_wood(OAK + Vector2(-110, 40), mini(10, n * 2), 1.25); if n > 5: draw_wood(OAK + Vector2(-44, 46), (n - 5) * 3, 1.25)
		"yr_pile": draw_wood(e.p, int(e.n), 1.1)
		"yr_teller":
			var p := Vector2(816, 404); draw_circle(p + Vector2(0, 2), 12, Color(0, 0, 0, 0.22)); Art.person(self, G.npc_sheet(String(e.id)), p + Vector2(0, 8), Vector2.LEFT, false, tms)
			if String(e.id) == "pip": Art.animal(self, "pt_dog_beagle", p + Vector2(26, 26), Vector2.LEFT, false, tms, 1.5)
		"yr_lamp": Art.piece(self, "tf_lamp", Vector2(760, 268), 1.0); halo(Vector2(760, 254), 60.0, Color(1.0, 0.80, 0.44), 0.42)
		_: super(e, f, tms)
func draw_hud(o: Vector2, f: Font) -> void:
	if tl != "" and room == "inn":      # the lamps turned down, and the fire
		var t: float = float(Time.get_ticks_msec()) / 1000.0
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.05, 0.03, 0.10, 0.32)); halo(Vector2(760, 372), 260.0 + 6.0 * sin(t * 7.0) * sin(t * 2.3), Color(1.0, 0.62, 0.28), 0.30)
	super(o, f)

func audit_points() -> Dictionary:
	var pts: Dictionary = super(); pts["the oak"] = OAK + Vector2(0, 40); return pts
