extends "res://world_tale.gd"
# v3.8: storylines that ask you something. Seven choices, each kept in G.s.pk (`pk(id)`), each with something to show for it:
#   vault   what becomes of the Guild's unpaid wages            gate    whether Thistle's gate has a latch on it
#   obs     who looks through the telescope first               fish_*  whether a legendary fish goes on the wall or back in the water
#   bridge  iron and planks, or a stone arch (`alts` on the stage in stories.gd; it's paid for as you pick it)
# A question that's been asked is kept in G.s.pk_ask until it's answered, so backing out, or quitting, only means being asked again.

const PICKS := {
	"vault": {"story": "vault", "st": 3, "pre": [["Pip", "There was something in the bottom of the chest."], ["", "Pip's put them out on the counter in a row. Eleven small brown envelopes. Each one's got a name on it, and a sum of money, in the same careful hand."],
			["Pip", "Wages. The week of the Calling. They went down on the Monday, and pay day was the Friday."], ["Pip", "Nobody could bring themselves to spend it. So somebody locked it in a hill."]],
		"ask": "Eleven pay packets. What would they have wanted?", "opt": [
			{"id": "home", "label": "\"Take them round. They've families.\"", "say": [["Pip", "They've grandchildren, some of them. I'll need a hat. You can't do this without a hat."], ["", "It takes Pip all evening. At the last door nobody says anything, and then somebody says, \"She always said it'd turn up.\""]]},
			{"id": "shelf", "label": "\"Put them back. Leave the door open.\"", "say": [["Pip", "On a shelf. In a row. Where you can see them."], ["Pip", "So if one of them did walk in, on a Friday, we could say, it's here. We kept it."], ["", "Pip straightens the last one. Then straightens it back."]]},
			{"id": "next", "label": "\"Spend it on whoever goes down next.\"", "say": [["Pip", "On a stretcher. And somebody to carry the other end of it."], ["Pip", "They'd have liked that. They'd have said, about time."], ["", "(From now on, if you come to grief, the Guild fetches you home. It never costs you a thing.)"]]}]},
	"gate": {"story": "stray", "st": 2, "pre": [["Bree", "One thing. The gate."], ["Bree", "I can put a latch on it, and she's safe, and that's that. Or I leave it off. She'd come and go."], ["", "The goat's stopped chewing. She couldn't possibly know what you're talking about."]],
		"ask": "Should Thistle's gate have a latch?", "opt": [
			{"id": "latch", "label": "\"Latch it. She's been out in enough weather.\"", "say": [["Bree", "She has, too. Right. Latch."], ["Bree", "She'll complain for a week. Then you won't be able to shift her off that straw with a shovel."]]},
			{"id": "open", "label": "\"Leave it off.\"", "say": [["Bree", "You'll wake up some mornings and there'll be no goat."], ["Bree", "...No, I think so as well. I just wanted somebody else to say it."]]}]},
	"obs": {"story": "", "st": -1, "pre": [["", "There are feet on the stairs. They stop, and start again, and stop."], ["Fenn", "It's only me. I'm not here. I've come up for a cloth."], ["", "He hasn't looked at the telescope. He's looking at the floor beside it, very hard."]],
		"ask": "It's dark. The shutter's open. Fenn's had the key for eleven years.", "opt": [
			{"id": "you", "label": "\"You first.\"", "say": [["Fenn", "No. No, it's your stone, it's your money, I couldn't..."], ["", "He bends down. He doesn't move for so long that you wonder if he's all right."], ["Fenn", "She used to say they were closer than Brookside. I thought it was a joke."], ["Fenn", "Go on. Quick. She's moving. You've to keep turning the little wheel. I'd forgotten the little wheel."]]},
			{"id": "me", "label": "Look first, and tell him what you see", "say": [["", "You tell him. There's a big one, and it isn't white, it's more the colour of a lamp in somebody's window. There's a little one tucked in beside it."], ["Fenn", "There's two?"], ["Fenn", "It's down as one. In the book. She's got it down as one, with a question mark."], ["", "He finds a pencil. He rubs out the question mark, and it takes him three goes."]]},
			{"id": "out", "label": "\"Come outside a minute first.\"", "say": [["", "You both stand on the hill. It takes a while for your eyes to come round. Then it's all there, right down to the hedges."], ["Fenn", "I've been so worried about the glass. I'd forgotten you can just look up."], ["Fenn", "All right. All right, I'm ready. After you. No. Both. You do the left eye."]]}]},
	"fish_dawnkoi": {"story": "", "st": -1, "pre": [["", "She's on the grass by the pond, and the sun's coming up on her. She's exactly the colour Wren said."], ["", "She isn't struggling. She's just getting her breath back, the same as you."]],
		"ask": "The Dawn koi. Nobody's watching.", "opt": [
			{"id": "wall", "label": "Take her home for the wall", "say": [["", "You wrap her in your coat, colour and all."]]},
			{"id": "free", "label": "Let her go", "say": [["", "You hold her the right way up until she remembers how. Then she isn't there."], ["", "There's a scale on your sleeve. It stays gold right up until you're indoors."]]}]},
	"fish_lionmane": {"story": "", "st": -1, "pre": [["", "He lies on the boards with his mane up, and it catches the harbour lights, every spine of it. He's enormous. He looks furious."], ["", "There's a window open, up at the harbour office. It shuts, very quietly, so as not to put you off."]],
		"ask": "The Lionmane. Thirty years, Odo's been telling them.", "opt": [
			{"id": "wall", "label": "Keep him. Let them all see.", "say": [["", "Odo's down the pier before you've got your gloves off. He doesn't say a word. He just goes and fetches everybody."]]},
			{"id": "free", "label": "Let him go", "say": [["", "You roll him in with your boot, because of the spines. He goes under the lights once, slowly, so there's no mistake about it."], ["", "Up at the office, somebody says \"HA\", all on his own, in the dark."]]}]},
	"fish_millqueen": {"story": "", "st": -1, "pre": [["", "She's as long as your arm, and there's moss on her. There's an old hook in her lip, worn smooth as a ring."], ["", "It's a home-made one. Somebody bent that out of a hairpin."]],
		"ask": "The Millpond queen. Somebody's had her before, and let her off.", "opt": [
			{"id": "wall", "label": "Take her home for the wall", "say": [["", "You leave the hook where it is. It's hers by now."]]},
			{"id": "free", "label": "Do what Gran did", "say": [["", "You take your own hook out, and leave the hairpin. She goes down through the leaves without moving a single one."]]}]},
	"fish_frostfin": {"story": "", "st": -1, "pre": [["", "It comes up through the ice with a noise like a glass being put down. It's so cold that it smokes."], ["", "It's the only thing awake for a mile around. So are you."]],
		"ask": "The Frostfin. It won't last long out here.", "opt": [
			{"id": "wall", "label": "Take it home for the wall", "say": [["", "You carry it home at arm's length. Your eyebrows freeze."]]},
			{"id": "free", "label": "Let it go", "say": [["", "It hangs just under the ice for a moment, the right way up, looking at you with its head on one side. Then it goes back to work."]]}]}}

# what somebody says about it, the next time you talk to them: pick -> [who, {answer: lines}]
const PICK_TOLD := {
	"obs": ["fenn", {"you": [["Fenn", "I've written it up. \"First light, by F.\" Then I sat there. Then I put, \"and friend.\""]], "me": [["Fenn", "I've put you in the book. It's a double star, and you're the authority. There'll be letters. There won't. But there could be."]],
		"out": [["Fenn", "I go and stand outside now, before. Five minutes. Marta asked if I was locked out."]]}],
	"fish_dawnkoi": ["wren", {"wall": [["Wren", "Is she really that colour? In the house? I'll come and see her. I'll take my hat off."]], "free": [["Wren", "You had her, and you put her back."], ["", "She doesn't say anything else. But there's a jar of honey in your bag when you get home, and you didn't buy it."]]}],
	"fish_lionmane": ["odo", {"wall": [["Odo the Harbour Master", "They've ALL been to look. Every one of them. I've had an apology in writing. It's framed."]], "free": [["Odo the Harbour Master", "You had him on the boards. I saw. I didn't see."],
		["Odo the Harbour Master", "They still don't believe me. I went in there last night, and they were all laughing, and I just had my drink. It was the best drink I've ever had."]]}],
	"fish_millqueen": ["tolly", {"wall": [["Tolly the Diver", "That hook. That's a hairpin, that is. ...That's Gran's hairpin."], ["Tolly the Diver", "She never told me she'd had her. She said, \"Nobody's ever caught her.\" She looked right at me."]],
		"free": [["Tolly the Diver", "A hairpin? In her lip?"], ["", "He sits down on the step. He's laughing, or something like it."], ["Tolly the Diver", "Gran. You sly old... So that's two of you, then. That's two that had the sense."]]}],
	"fish_frostfin": ["wick", {"wall": [["Wick", "Don't hang it over the bed. You'll get a chest."]], "free": [["Wick", "Good. Somebody should be up. In the winter, in the night. I always feel a bit better, knowing there's two of us."]]}]}

var pick_soon := ""      # a question that waits for the catch to finish

func pk(id: String) -> String: return G.pk(id)

func pick_start(id: String) -> void:
	G.s["pk_ask"] = id; G.save()
	tell(PICKS[id].pre, pick_menu.bind(id))
func pick_menu(id: String) -> void:
	open_menu(String(PICKS[id].ask), PICKS[id].opt.map(func(q): return {"label": q.label, "id": q.id}), func(c): picked(id, String(c)); return false)
	menu_dy = 268.0; asking = id
var asking := ""        # which question's on the screen: the world stays lit behind it, with whoever or whatever it's about in it
func _process(dt: float) -> void:
	super(dt)
	if mode != "menu": asking = ""
	quiet = quiet or asking != ""
	if asking != "": menu_dy = 330.0 if asking == "obs" else -36.0 if (get_viewport().get_canvas_transform() * P.pos).y > 380.0 else 268.0      # never on top of what it's about
func draw_hud(o: Vector2, f: Font) -> void:
	if asking != "" and fw < 0:
		var t := float(Time.get_ticks_msec())
		if asking.begins_with("fish_"):
			var at: Vector2 = P.pos + Vector2(74, 8); var nm: String = "f_i_" + asking.trim_prefix("fish_")
			for k in 5: draw_circle(at - Vector2(0, 14), 46.0 - float(k) * 8.0, Color(1.0, 0.92, 0.66, 0.05))
			Art.shadow(self, at, 24.0, 0.35); Art.piece(self, nm, at + Vector2(0, 2.0 - 3.0 * maxf(0.0, sin(t / 260.0))), 2.0)
		elif asking == "obs": Art.shadow(self, P.pos + Vector2(64, 14), 14.0, 0.35); Art.person(self, who_sheet("Fenn"), P.pos + Vector2(64, 14), Vector2.LEFT, false, t, 2.0)
	super(o, f)
func picked(id: String, c: String) -> void:
	var o: Dictionary = {}
	for q in PICKS[id].opt: if String(q.id) == c: o = q
	if o.is_empty(): return
	if not G.s.has("pk"): G.s["pk"] = {}
	G.s.pk[id] = c; G.s.erase("pk_ask"); var after: Callable = Callable()
	match id + ":" + c:
		"vault:home": for n in G.NPCS: G.add_friend(n, 8)
		"vault:shelf": G.add_friend("pip", 25)
		"gate:latch": G.add_friend("bree", 10)
		"gate:open": G.add_friend("bree", 10)
	if id == "obs": G.add_friend("fenn", 10); after = func(): obs_interact("ob:scope")
	if id.begins_with("fish_"):
		var k := id.trim_prefix("fish_"); G.leg_landed(k, c == "free"); var msg: String = St.done_text(String(G.LEGENDS[k].story))
		if c == "free": G.add_friend(String(St.STORIES[String(G.LEGENDS[k].story)].who), 15)
		after = func(): toast(msg, 5.0)
	G.save(); tell(o.say, after)

func vx_tick(dt: float) -> void:
	super(dt)
	if mode == "play" and fw < 0 and G.s.has("pk_ask") and act.is_empty() and not Tr.busy():
		if pick_soon != "": var p := pick_soon; pick_soon = ""; toast_t = 0.0; pick_start(p); return
		if PICKS.has(String(G.s.pk_ask)): pick_menu(String(G.s.pk_ask))
		else: G.s.erase("pk_ask")

# a storyline step that ends in a question
func story_talk(id: String) -> void:
	var so: Dictionary = St.npc_option(id); var sid: String = String(so.get("id", "")); var was: int = St.stage_i(sid) if sid != "" else -1
	var alts: Array = St.stage(sid).get("alts", []) if sid != "" and St.status(sid) == "active" else []
	if not alts.is_empty() and String(St.stage(sid).do) == "bring":
		var its: Array = []
		for k in alts.size(): its.append({"label": "%s  (%s)" % [String(alts[k].label), St.bring_text(alts[k])], "id": str(k) if St.can_bring(alts[k]) else "__%d" % k})
		its.append({"label": "Not yet", "id": "no"})
		open_menu(String(St.stage(sid).ask), its, func(c):
			if String(c).is_valid_int(): bridge_paid(id, sid, int(String(c)))
			return false)
		return
	super(id)
	if sid == "" or St.stage_i(sid) == was: return
	for p in PICKS: if String(PICKS[p].story) == sid and int(PICKS[p].st) == was and pk(p) == "": G.s["pk_ask"] = p; dlg_done = pick_start.bind(p)

func bridge_paid(npc: String, sid: String, k: int) -> void:
	var a: Dictionary = St.stage(sid).alts[k]; var r: Dictionary = St.npc_act(npc, sid, k)
	if not G.s.has("pk"): G.s["pk"] = {}
	G.s.pk["bridge"] = String(a.id); G.save(); tell(r.lines, func(): if String(r.toast) != "": toast(String(r.toast), 4.0))

func obs_interact(id: String) -> bool:
	if id == "ob:scope" and G.night_now() and pk("obs") == "" and G.stars_seen() == 0: pick_start("obs"); return true
	return super(id)

func start_fish(sea: bool = false) -> void:
	super(sea)
	if not fs.is_empty() and fs.has("wait") and not fs.has("own") and not bool(fs.get("river", false)) and not bool(fs.get("wood", false)) and not bool(fs.get("tide", false)) and G.freed_in(G.water_of(bool(fs.get("sea", false)), bool(fs.get("pond", false)))): fs.wait = float(fs.wait) * 0.85
func leg_caught(k: String) -> bool:      # the first one you land is a question
	if G.flag_get("trophy_" + k) or G.flag_get("freed_" + k): return false
	pick_soon = "fish_" + k; G.s["pk_ask"] = pick_soon; return true

func npc_talk(id: String) -> void:
	for p in PICK_TOLD:
		if String(PICK_TOLD[p][0]) == id and pk(p) != "" and not G.flag_get("told_" + p):
			G.set_flag("told_" + p)
			if p == "fish_dawnkoi" and pk(p) == "free": G.inv_add("crops", "honey", 1)
			G.add_friend(id, 5); G.save(); tell(PICK_TOLD[p][1][pk(p)]); return
	super(id)

# ---- something to show for it
const KID_AT := Vector2(872, 520)
func kid_here() -> bool: return pk("gate") == "open" and St.status("stray") == "done" and int(G.s.day) >= int(St.rec("stray").get("t0", 0)) + 4      # Thistle had one out on the fell
func vx_scene_enter(r: String) -> void:
	super(r)
	if r == "pasture" and mode == "play" and kid_here() and not G.flag_get("kid_met"):
		G.set_flag("kid_met"); G.add_friend("bree", 10); G.save()
		tell([["", "The gate's open, the way you left it. There's Thistle. And behind Thistle, about a foot off the ground, there's another one."], ["", "It looks at you. It looks at Thistle, to see what she makes of you. Thistle goes on eating."], ["", "It comes out."]])
func vx_room_target(p: Vector2) -> Dictionary:
	var t: Dictionary = super(p)
	if t.is_empty() and room == "pasture" and kid_here() and p.distance_to(KID_AT) < 60.0: return {"id": "pk:kid", "pos": KID_AT, "r": 60.0, "label": "The kid (it's got your bootlace)"}
	if t.is_empty() and room == "vault" and pk("vault") != "" and p.distance_to(Vector2(896, 392)) < 70.0: return {"id": "pk:pay", "pos": Vector2(896, 392), "r": 70.0, "label": "Eleven names"}
	return t
func vx_interact(id: String) -> bool:
	match id:
		"pk:kid": Sfx.play("sheep", -8.0); G.set_flag("kid_pet"); toast("It butts you in the shin. That's a yes.", 2.5); return true
		"pk:pay":
			tell([["", {"home": "Eleven pale squares on the shelf, where the envelopes stood. Somebody's dusted round them.", "shelf": "Eleven envelopes, in a row. It's all still there. There's a pen beside them, in case anybody needs to sign.",
				"next": "Eleven names, painted along the poles of a stretcher. It's never been used. That's the idea."}[pk("vault")]]]); return true
	return super(id)
func vx_room_ds(ds: Array) -> void:
	super(ds)
	if room == "pasture" and kid_here(): ds.append({"y": KID_AT.y, "k": "vx", "w": "pk_kid"})
	if room == "vault" and pk("vault") != "": ds.append({"y": 330.0, "k": "vx", "w": "pk_pay"})
func vx_draw_ds(d: Dictionary, f: Font, tms: float) -> void:
	match String(d.get("w", "")):
		"pk_kid":
			var t := float(Time.get_ticks_msec()); var hop: float = maxf(0.0, sin(t / 180.0)) * 7.0 if fmod(t, 5200.0) < 1100.0 else 0.0
			Art.shadow(self, KID_AT, 11.0, 0.3); Art.animal(self, "fr_goat_blonde", KID_AT - Vector2(0, hop), Vector2.LEFT if fmod(t, 9000.0) < 4500.0 else Vector2.RIGHT, hop > 0.0, t, 1.35)
		"pk_pay":
			var o := Vector2(846, 326); draw_rect(Rect2(o + Vector2(-6, 14), Vector2(116, 6)), Color("4a3226")); draw_rect(Rect2(o + Vector2(-6, 14), Vector2(116, 2)), Color("8a6344"))
			for i in 11:
				var e := o + Vector2(float(i) * 9.6, 4)
				if pk("vault") == "shelf": draw_rect(Rect2(e, Vector2(8, 10)), Color("c9a36b")); draw_rect(Rect2(e, Vector2(8, 2)), Color("e9ddbf")); draw_rect(Rect2(e + Vector2(2, 5), Vector2(4, 1)), Color("4a3226"))
				elif pk("vault") == "home": draw_rect(Rect2(e + Vector2(0, 8), Vector2(8, 2)), Color(0.9, 0.84, 0.7, 0.35))
			if pk("vault") == "next": draw_rect(Rect2(o + Vector2(0, 2), Vector2(104, 9)), Color("d8cdb4")); draw_rect(Rect2(o + Vector2(-10, 0), Vector2(124, 3)), Color("8a6344")); draw_rect(Rect2(o + Vector2(-10, 10), Vector2(124, 3)), Color("8a6344"))
		_: super(d, f, tms)
