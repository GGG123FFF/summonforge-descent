extends Node
# Storylines (autoload "St"). Multi-stage quests that live on top of the villager, hearts, mail and
# day systems in g.gd. Everything is saved inside G.s.story, so it travels with the normal save.
#
# A storyline: a giver, a hearts/day/flag requirement to be offered, and a list of stages.
# Stage kinds ("do"):
#   talk   - speak to npc (the "Story" option in their menu). Shows the stage's lines.
#   bring  - hand npc gold / ore / items (any quality) through the same option.
#   visit  - walk into a room (world calls St.on_visit).
#   count  - a counter reaches goal (world/G call St.bump(key)). Counters are per stage.
#   flag   - a G flag becomes true (checked whenever anything happens).
#   wait   - this many days pass after the stage began.
# Rewards run when the last stage completes: gold, items, ore, friendship points, flags, a letter.
#
# Our hook over Stardew's quest log: every storyline is offered by a villager only once they trust
# you (hearts), finishing one always changes the valley (a new place, a new machine, a new animal),
# and the journal names who to see next, so nothing is a fetch quest with no reason behind it.

const STORIES := {
	"seed": {"n": "The Seed Keeper's Ledger", "who": "marta", "sys": "Farming", "hearts": 1, "day": 3,
		"blurb": "At the west end of the village stands the Old Seed House, shut since the last keeper died. Marta thinks the valley's crops have been getting weaker ever since.",
		"stages": [
			{"t": "Ask Marta about the old seed house at the west end of the village.", "do": "talk", "npc": "marta",
				"lines": [["Marta", "You've been asking where my seed comes from. Honestly? Further every year, and worse every year."],
					["Marta", "There's a seed house at the west end of the village. Old Hesper kept a ledger of every crop in the valley, and every spring she'd send out seed that came up stronger than the last."],
					["Marta", "Nobody's opened it since she died. Here, it's her key. I could never bring myself to go in."],
					["", "(The Old Seed House is open now: the ivy-covered house at the west end of the village.)"]], "flag": "seedhouse_open"},
			{"t": "Visit the Old Seed House, at the west end of the village.", "do": "visit", "room": "seedhouse"},
			{"t": "Fill the ledger: donate 4 different crops at Hesper's desk.", "do": "count", "key": "ledger", "live": "ledger_count", "goal": 4},
			{"t": "Show Wren the ledger. She may know what Hesper's notes mean.", "do": "talk", "npc": "wren",
				"lines": [["Wren", "Hesper's hand! I'd know it anywhere. She bred seed the way I breed bees, a little stronger each year."],
					["Wren", "See these marks? Every crop you lay in the ledger, she'd keep back the best seed of it. An heirloom strain."],
					["Wren", "Fill her shelves and those crops will come up kinder for you: now and then a spare one at harvest, and finer quality more often."]]},
			{"t": "Fill the ledger: donate 9 different crops.", "do": "count", "key": "ledger", "live": "ledger_count", "goal": 9},
			{"t": "Complete the ledger: one of every crop the valley grows (13).", "do": "count", "key": "ledger", "live": "ledger_count", "goal": 13},
			{"t": "Tell Marta the ledger is whole again.", "do": "talk", "npc": "marta",
				"lines": [["Marta", "Every page? Every one?"],
					["Marta", "Then this spring's seed will come up like it did when I was a girl. Hesper would have liked you."],
					["Marta", "From now on my seed costs you a fifth less. Keepers don't pay full price. That was always the rule."]]}],
		"reward": {"gold": 1200, "friend": {"marta": 20, "wren": 10}, "flag": "seed_keeper",
			"text": "The Seed Keeper: Marta's seed is 20% cheaper for you, and every crop in the ledger grows as an heirloom strain."}},
	"stray": {"n": "The Thistledown Stray", "who": "bree", "sys": "Animals", "hearts": 1, "day": 2,
		"blurb": "Something has been getting into the hay at Thistledown Pasture at night. Bree has a theory, and a soft spot for strays.",
		"stages": [
			{"t": "Ask Bree what's been getting into the pasture.", "do": "talk", "npc": "bree",
				"lines": [["Bree", "There's a goat in your pasture. Not one of yours, and not one of anybody's, as far as I can tell."],
					["Bree", "Half wild. She's had kids out on the fell, I'd bet. Thin as a rail."],
					["Bree", "Leave her a bit of hay by the old post, a few days running. Don't chase her. Let her decide."]]},
			{"t": "Leave hay at the pasture post on 3 different days.", "do": "count", "key": "stray_hay", "goal": 3},
			{"t": "Bring Bree 250g and 3 ore to mend the pasture fence, so the stray has somewhere safe to stay.", "do": "bring", "npc": "bree", "gold": 250, "ore": 3,
				"lines": [["Bree", "She's been sleeping by your post. That's as good as a yes from a goat."],
					["Bree", "Right. New rails, new hinges, and she'll not wander back to the fell. Give it a day to set."]]},
			{"t": "Give the fence a day to set.", "do": "wait", "days": 1},
			{"t": "Go to Thistledown Pasture and bring the stray home.", "do": "count", "key": "stray_home", "goal": 1}],
		"reward": {"gold": 0, "friend": {"bree": 20}, "flag": "stray_kept", "herd": "goat",
			"text": "Thistle the goat joins your herd, already devoted to you. Well-loved animals give finer produce."}},
	"quarry": {"n": "Brann's Old Quarry", "who": "brann", "sys": "Mining", "hearts": 2, "day": 4,
		"blurb": "The quarry up the mountain pass fed the whole valley's forges until the bridge fell, and something moved into the old seam.",
		"stages": [
			{"t": "Ask Brann about the quarry up the mountain pass.", "do": "talk", "npc": "brann",
				"lines": [["Brann", "My grandfather cut stone up there. The good seam, the one that runs gold when it's wet."],
					["Brann", "Bridge came down in a storm before I was apprenticed. Nobody's been over since, except whatever made its bed in the seam."],
					["Brann", "Stone and iron. Bring me the iron and my lads will throw a bridge back over in a day."]]},
			{"t": "Bring Brann 400g and 10 ore for the new bridge.", "do": "bring", "npc": "brann", "gold": 400, "ore": 10,
				"lines": [["Brann", "That's the stuff. We'll be up there at first light."]]},
			{"t": "Brann's crew is rebuilding the quarry bridge. Give it a day.", "do": "wait", "days": 1},
			{"t": "Cross the new bridge into the Old Quarry, off the mountain pass.", "do": "visit", "room": "quarry"},
			{"t": "Something sleeps in the old seam. Wake it, and put it back to sleep.", "do": "flag", "flag": "land_quarry"},
			{"t": "Tell Brann the seam is clear.", "do": "talk", "npc": "brann",
				"lines": [["Brann", "A colossus? Made of the seam itself? And you walked down there with a pick."],
					["Brann", "Here. Blasting charges, my grandfather's mix. Set one in the glowing face of the seam and stand well back."],
					["Brann", "I'll keep a few on the shelf for you. For a price. I'm fond of you, I'm not daft."]]}],
		"reward": {"gold": 600, "friend": {"brann": 20}, "flag": "quarry_charges", "items": {"quarry_charge": 3},
			"text": "Brann now sells quarry charges. Set one in the quarry's glowing seam for a big haul."}},
	"mirror": {"n": "The Millpond Mirror", "who": "tolly", "sys": "Fishing", "hearts": 1, "day": 5,
		"blurb": "Tolly lost something in the Thistledown millpond years ago, and has never stopped looking for it.",
		"stages": [
			{"t": "Ask Tolly about the millpond at Thistledown.", "do": "talk", "npc": "tolly",
				"lines": [["Tolly", "I dive the harbour, the fen, anywhere with a bottom to it. Not the millpond. Never the millpond."],
					["Tolly", "My gran's locket went in off the old mill wheel when I was six. I watched a big silver carp take it, plain as day."],
					["Tolly", "Mirror carp live forty years. She's still down there. Fish the pond for me? Get to know it first."]]},
			{"t": "Catch 5 fish in the Thistledown millpond.", "do": "count", "key": "pond_fish", "goal": 5},
			{"t": "Catch a mirror carp in the millpond (spring to autumn).", "do": "count", "key": "pond_mirror", "goal": 1},
			{"t": "Bring Tolly what you found inside the carp.", "do": "talk", "npc": "tolly",
				"lines": [["Tolly", "That's... that's it. That's her locket. Still shut."],
					["Tolly", "She kept a lock of my grandad's hair in it. Still there. Forty years under the water."],
					["Tolly", "I don't know how to thank you. Take this. Gran would want a fisher to have it."]]}],
		"reward": {"gold": 500, "friend": {"tolly": 25}, "items": {"pearl": 1}, "flag": "mirror_done",
			"text": "Tolly's gran's pearl, and her thanks. The millpond's mirror carp bite a little more often for you now."}},
}
const ORDER := ["seed", "stray", "quarry", "mirror"]

# ---------------------------------------------------------------- state
func st() -> Dictionary:
	if not G.s.has("story") or typeof(G.s.story) != TYPE_DICTIONARY: G.s["story"] = {}
	return G.s.story

func rec(id: String) -> Dictionary:
	return st().get(id, {})

func status(id: String) -> String:
	var r := rec(id)
	if bool(r.get("done", false)): return "done"
	if not r.is_empty(): return "active"
	return "ready" if can_start(id) else "locked"

func can_start(id: String) -> bool:
	var d: Dictionary = STORIES[id]
	if not rec(id).is_empty(): return false
	return G.hearts(String(d.who)) >= int(d.hearts) and int(G.s.day) >= int(d.day)

func stage_i(id: String) -> int:
	return int(rec(id).get("st", 0))

func stage(id: String) -> Dictionary:
	var d: Dictionary = STORIES[id]
	var i := stage_i(id)
	if status(id) != "active" or i >= (d.stages as Array).size(): return {}
	return d.stages[i]

func start(id: String) -> void:
	if not can_start(id): return
	st()[id] = {"st": 0, "t0": int(G.s.day), "n": 0}

func count_of(id: String) -> int:
	# some counters read the world directly (the ledger counts its own pages), so nothing is lost
	# between stages and nothing can be counted twice
	var sg := stage(id)
	if sg.has("live"): return int(G.call(String(sg.live)))
	return int(rec(id).get("n", 0))

# a stage is satisfied when its own condition holds right now
func stage_met(id: String) -> bool:
	var sg := stage(id)
	if sg.is_empty(): return false
	match String(sg.do):
		"count": return count_of(id) >= int(sg.goal)
		"flag": return G.flag_get(String(sg.flag))
		"wait": return int(G.s.day) >= int(rec(id).t0) + int(sg.days)
	return false

func advance(id: String) -> String:
	var r := rec(id)
	var sg := stage(id)
	if sg.has("flag") and String(sg.do) == "talk": G.set_flag(String(sg.flag))
	var keep_n: int = int(r.get("n", 0))
	r.st = int(r.st) + 1
	r.t0 = int(G.s.day)
	# a counter that keeps the same key carries over (the ledger counts 4, then 9, then 13)
	var nx := stage(id)
	if nx.is_empty() or String(nx.get("key", "")) != String(sg.get("key", "")): r.n = 0
	else: r.n = keep_n
	if int(r.st) >= (STORIES[id].stages as Array).size(): return finish(id)
	# the next stage may already be met (a flag you already hold, a count you already have)
	if stage_met(id): return advance(id)
	return ""

func finish(id: String) -> String:
	var r := rec(id)
	r.done = true
	var rw: Dictionary = STORIES[id].reward
	if int(rw.get("gold", 0)) > 0: G.s.gold = int(G.s.gold) + int(rw.gold)
	for who in rw.get("friend", {}): G.add_friend(String(who), int(rw.friend[who]))
	for it in rw.get("items", {}): G.inv_add("crops", String(it), int(rw.items[it]))
	if rw.has("flag"): G.set_flag(String(rw.flag))
	if String(rw.get("herd", "")) == "goat": add_stray()
	G.stat_add("stories")
	return "Storyline complete: %s. %s" % [STORIES[id].n, String(rw.text)]

# Thistle: a goat that has already decided you're hers, so she gives gold-quality milk from day one
func add_stray() -> void:
	for a in G.s.herd:
		if String(a.get("name", "")) == "Thistle": return
	var pens: int = int(G.s.get("ranch", 0)) + 1
	G.s.herd.append({"k": "goat", "fed": false, "ready": false, "pet": false, "love": 30, "sh": "fr_goat_blonde", "yg": false, "age": 0, "pen": int(G.s.herd.size()) % pens, "name": "Thistle"})

# ---------------------------------------------------------------- hooks the world calls
# a counter moves on (only while the matching stage is current); returns a line worth toasting
func bump(key: String, n: int = 1) -> String:
	var out := ""
	for id in ORDER:
		var sg := stage(id)
		if sg.is_empty() or String(sg.do) != "count" or String(sg.key) != key: continue
		var r := rec(id)
		r.n = int(r.get("n", 0)) + n
		if count_of(id) >= int(sg.goal):
			var fin := advance(id)
			out = fin if fin != "" else "%s: %s" % [STORIES[id].n, String(stage(id).get("t", ""))]
		else:
			out = "%s: %d/%d" % [STORIES[id].n, count_of(id), int(sg.goal)]
	return out

func on_visit(room: String) -> String:
	var out := ""
	for id in ORDER:
		var sg := stage(id)
		if sg.is_empty() or String(sg.do) != "visit" or String(sg.room) != room: continue
		var fin := advance(id)
		out = fin if fin != "" else "%s: %s" % [STORIES[id].n, String(stage(id).get("t", ""))]
	return out

# flags and waits are checked whenever the world asks (on waking, after a fight, on entering a place)
func refresh() -> Array:
	var out: Array = []
	for id in ORDER:
		var guard := 0
		while status(id) == "active" and stage_met(id) and guard < 8:
			guard += 1
			var fin := advance(id)
			out.append(fin if fin != "" else "%s: %s" % [STORIES[id].n, String(stage(id).get("t", ""))])
	return out

# morning: new offers arrive as a letter from the villager, once each; finished waits move on
func day_tick(news: Array) -> void:
	var told: Dictionary = G.s.get("story_told", {})
	for id in ORDER:
		if status(id) == "ready" and not told.has(id):
			told[id] = true
			var d: Dictionary = STORIES[id]
			G.s.mail.append({"who": String(G.NPCS[d.who].n), "text": "Could you come and see me when you've a minute? There's something I'd like your help with. (New storyline: %s. Check your journal.)" % d.n})
			news.append("A letter from %s: a new storyline is waiting." % String(G.NPCS[d.who].n).split(" ")[0])
	G.s["story_told"] = told
	for line in refresh(): news.append(line)

# ---------------------------------------------------------------- villagers
# what this villager has for you right now: an offer to start, or a stage that's theirs to close
func npc_option(npc: String) -> Dictionary:
	for id in ORDER:
		var d: Dictionary = STORIES[id]
		if status(id) == "ready" and String(d.who) == npc:
			return {"id": id, "label": "Story: %s  (new)" % d.n}
		var sg := stage(id)
		if sg.is_empty() or String(sg.get("npc", "")) != npc: continue
		if String(sg.do) == "talk": return {"id": id, "label": "Story: %s" % d.n}
		if String(sg.do) == "bring": return {"id": id, "label": "Story: hand over %s" % bring_text(sg)}
	return {}

func bring_text(sg: Dictionary) -> String:
	var parts: Array = []
	if int(sg.get("gold", 0)) > 0: parts.append("%dg" % int(sg.gold))
	if int(sg.get("ore", 0)) > 0: parts.append("%d ore" % int(sg.ore))
	for it in sg.get("items", {}): parts.append("%d %s" % [int(sg.items[it]), G.item_name(String(it)).to_lower()])
	return ", ".join(parts)

func can_bring(sg: Dictionary) -> bool:
	if int(G.s.gold) < int(sg.get("gold", 0)): return false
	if int(G.s.ore) < int(sg.get("ore", 0)): return false
	for it in sg.get("items", {}):
		if G.crops_of(String(it)) < int(sg.items[it]): return false
	return true

# runs the villager side of a storyline: returns {"lines": [[who, text]...], "toast": String}
func npc_act(npc: String, id: String) -> Dictionary:
	var d: Dictionary = STORIES[id]
	if status(id) == "ready":
		start(id)
		var out := {"lines": [[String(G.NPCS[npc].n), String(d.blurb)]], "toast": "Storyline started: %s" % d.n}
		var sg0 := stage(id)
		# most stories open with a conversation with the giver: run it straight away
		if String(sg0.do) == "talk" and String(sg0.npc) == npc:
			var r0 := npc_act(npc, id)
			out.lines.append_array(r0.lines)
			out.toast = r0.toast
		return out
	var sg := stage(id)
	if sg.is_empty(): return {"lines": [], "toast": ""}
	if String(sg.do) == "talk":
		var lines: Array = (sg.lines as Array).duplicate(true)
		var fin := advance(id)
		return {"lines": lines, "toast": fin if fin != "" else "%s: %s" % [d.n, String(stage(id).get("t", ""))]}
	if String(sg.do) == "bring":
		if not can_bring(sg):
			return {"lines": [[String(G.NPCS[npc].n), "Not yet. I'll need %s." % bring_text(sg)]], "toast": ""}
		G.s.gold = int(G.s.gold) - int(sg.get("gold", 0))
		G.s.ore = int(G.s.ore) - int(sg.get("ore", 0))
		for it in sg.get("items", {}): G.inv_take("crops", String(it), int(sg.items[it]))
		var lines2: Array = (sg.get("lines", []) as Array).duplicate(true)
		var fin2 := advance(id)
		return {"lines": lines2, "toast": fin2 if fin2 != "" else "%s: %s" % [d.n, String(stage(id).get("t", ""))]}
	return {"lines": [], "toast": ""}

# ---------------------------------------------------------------- journal
func journal() -> Dictionary:
	var act: Array = []
	var ready: Array = []
	var done: Array = []
	for id in ORDER:
		var d: Dictionary = STORIES[id]
		match status(id):
			"active":
				var sg := stage(id)
				var prog := ""
				if String(sg.do) == "count": prog = "  %d/%d" % [mini(count_of(id), int(sg.goal)), int(sg.goal)]
				elif String(sg.do) == "wait": prog = "  (%d day%s)" % [maxi(0, int(rec(id).t0) + int(sg.days) - int(G.s.day)), "" if int(sg.days) == 1 else "s"]
				act.append({"id": id, "n": d.n, "sys": d.sys, "t": String(sg.t) + prog, "step": "Step %d of %d" % [stage_i(id) + 1, (d.stages as Array).size()]})
			"ready": ready.append({"id": id, "n": d.n, "sys": d.sys, "t": "%s has something to ask you." % String(G.NPCS[d.who].n)})
			"done": done.append({"id": id, "n": d.n, "sys": d.sys, "t": String(d.reward.text)})
			"locked":
				var need := "Get to know %s (%d heart%s)." % [String(G.NPCS[d.who].n), int(d.hearts), "" if int(d.hearts) == 1 else "s"]
				ready.append({"id": id, "n": "???", "sys": d.sys, "t": need, "locked": true})
	return {"active": act, "ready": ready, "done": done}
