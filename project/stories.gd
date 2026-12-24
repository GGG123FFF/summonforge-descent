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
				"ask": "Bree's walked round the gap in the fence twice, in case it's got smaller.", "pk": "fence", "alts": [
					{"id": "buy", "label": "Send for rails", "gold": 250, "ore": 3, "lines": [["Bree", "She's been sleeping by your post. That's as good as a yes from a goat."], ["Bree", "New rails, new hinges, and she'll not wander back to the fell. Give it a day to set."]]},
					{"id": "make", "label": "Cut them together", "ore": 3, "lines": [["Bree", "It's a FENCE. We made a fence! It leans a bit. I love that it leans."], ["Bree", "Give it a day to settle. She's already been to look. She's chewed the end."]],
						"work": {"do": "SAWING THE RAILS", "say": [["Bree", "You push, I pull. No, I push. No. Hang on."], ["Bree", "There's somebody watching us, behind the wall. She's got ears."], ["Bree", "Last one! Don't cheer. She'll think it's about her."]], "fin": "Nine rails. No two of them the same length. A goat walks out, looks them over one by one, and goes away again to think."}}],
				"lines": [["Bree", "She's been sleeping by your post. That's as good as a yes from a goat."],
					["Bree", "Right. New rails, new hinges, and she'll not wander back to the fell. Give it a day to set."]]},
			{"t": "Give the fence a day to set. Or lend Bree a hand.", "do": "wait", "days": 1,
				"hand": {"npc": "bree", "do": "HOLDING THE POST", "say": [["Bree", "Hold that upright. No. Upright. That's a lean."], ["Bree", "She's watching us. Behind the wall. Don't look."], ["Bree", "You looked."]],
					"fin": "The last rail goes in with an hour of light to spare. There's a goat standing on the wrong side of it, inspecting the work."}},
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
			{"t": "Bring Brann what he needs for the bridge: 400g and 10 ore for iron and planks, or 200g and 60 stone for an arch.", "do": "bring", "npc": "brann", "gold": 400, "ore": 10,
				"ask": "Brann's drawn two bridges on the back of a horseshoe box.", "pk": "bridge", "alts": [
					{"id": "iron", "label": "Iron and planks", "gold": 400, "ore": 10, "lines": [["Brann", "Iron. Good. It'll sing a bit, in the wind. I don't mind that."], ["Brann", "We'll be up there at first light."]]},
					{"id": "stone", "label": "A stone arch", "gold": 200, "stone": 60, "lines": [["Brann", "The arch. That's my grandfather's. That's his actual drawing. I only copied it out."], ["", "He folds the box up small and puts it inside his shirt."], ["Brann", "We'll be up there at first light. Before first light."]]}],
				"lines": [["Brann", "That's the stuff. We'll be up there at first light."]]},
			{"t": "Brann's crew is rebuilding the quarry bridge. Give it a day. Or lend Brann a hand.", "do": "wait", "days": 1,
				"hand": {"npc": "brann", "do": "DRIVING THE PEGS", "say": [["Brann", "Peg. Mallet. Mind the drop."], ["Brann", "My first master used to say, build it as if you'll have to walk back over it cross."], ["Brann", "Now jump on it. ...Go on. I'm not going to."]],
					"fin": "You jump on it. It holds. Brann nods, the way other people cheer."}},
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
	# the four legendary fish (v0.49): sighting, bait, catch. Each is offered only in its own season.
	"leg_dawn": {"n": "The Dawn Koi", "who": "wren", "sys": "Fishing", "hearts": 2, "day": 8, "se": 0,
		"blurb": "Wren swears a koi the colour of sunrise rises in the village pond at first light. Only in spring, and only for a moment.",
		"stages": [
			{"t": "Watch the village pond at first light (6am to 9am, spring).", "do": "count", "key": "sight_dawnkoi", "goal": 1},
			{"t": "Bring Wren 2 dandelions and an egg for blossom dough.", "do": "bring", "npc": "wren", "items": {"dandelion": 2, "egg": 1}, "give": {"bait_dawnkoi": 1},
				"lines": [["Wren", "You saw her? Then she's real, and I'm not just a mad woman who gets up too early."],
					["Wren", "Dandelion heads, an egg to bind it, rolled small. Koi are fussy. She'll smell the flowers before she sees the hook."],
					["Wren", "Fish the pond in spring with that in your bag. She bites once. Don't waste it."]]},
			{"t": "Fish the village pond in spring with the blossom dough in your bag.", "do": "count", "key": "leg_dawnkoi", "goal": 1}],
		"reward": {"gold": 300, "friend": {"wren": 20},
			"text": "The Dawn koi is mounted on your wall at home. Now and then, each spring, she rises in the village pond again.", "fish": "dawnkoi",
			"free": "You let the Dawn koi go. Things bite sooner in the village pond, and now and then, each spring, she comes up to see who it is."}},
	"leg_lion": {"n": "The Lionmane", "who": "odo", "sys": "Fishing", "hearts": 3, "day": 1, "se": 1,
		"blurb": "Odo has seen a fish with a mane like a lion's under the harbour lights on summer evenings. Nobody at the harbour believes him.",
		"stages": [
			{"t": "Watch the harbour on a summer evening (6pm to 9pm).", "do": "count", "key": "sight_lionmane", "goal": 1},
			{"t": "Bring Odo 3 herring and a squid for his chum.", "do": "bring", "npc": "odo", "items": {"herring": 3, "squid": 1}, "give": {"bait_lionmane": 1},
				"lines": [["Odo", "Ha! Told them. Thirty years I've told them."],
					["Odo", "Herring for the smell, squid for the oil. Chop it fine and tip it off the end of the pier."],
					["Odo", "Mind the spines when you land it. And you will land it. I've decided."]]},
			{"t": "Fish from the pier in summer with Odo's chum in your bag.", "do": "count", "key": "leg_lionmane", "goal": 1}],
		"reward": {"gold": 400, "friend": {"odo": 20},
			"text": "The Lionmane is mounted in your house, spines and all. Odo tells everyone he found it first.", "fish": "lionmane",
			"free": "You let the Lionmane go. Things bite sooner off the pier. Odo's the only other person who knows, and he's bursting."}},
	"leg_queen": {"n": "The Millpond Queen", "who": "tolly", "sys": "Fishing", "hearts": 3, "day": 1, "se": 2, "need": "mirror_done",
		"blurb": "The locket wasn't the only thing in the millpond. Tolly says something much older than the mirror carp lives under the mill wheel.",
		"stages": [
			{"t": "Watch the millpond on an autumn morning (6am to 11am).", "do": "count", "key": "sight_millqueen", "goal": 1},
			{"t": "Bring Tolly a mirror carp and 2 hazelnuts for Gran's paste.", "do": "bring", "npc": "tolly", "items": {"mirrorcarp": 1, "hazelnut": 2}, "give": {"bait_millqueen": 1},
				"lines": [["Tolly", "Gran called her the queen. Said she ate the mirror carp's babies and nobody else's."],
					["Tolly", "Gran's paste: carp, crushed hazelnut, a bit of patience. I've had the recipe in my head since I was six."],
					["Tolly", "Autumn, the millpond, early. She comes up when the leaves are on the water."]]},
			{"t": "Fish the millpond in autumn with Gran's paste in your bag.", "do": "count", "key": "leg_millqueen", "goal": 1}],
		"reward": {"gold": 500, "friend": {"tolly": 20},
			"text": "The Millpond queen is mounted in your house. Tolly came round to look at her and didn't say anything for a long time.", "fish": "millqueen",
			"free": "You let the Millpond queen go, the way Gran did. Things bite sooner in the millpond."}},
	"leg_frost": {"n": "The Frostfin", "who": "wick", "sys": "Fishing", "hearts": 2, "day": 1, "se": 3,
		"blurb": "Wick says the millpond keeps one fish awake all winter, and that it only ever bites through the ice.",
		"stages": [
			{"t": "Look through the ice hole at the millpond (winter, 6am to 8pm).", "do": "count", "key": "sight_frostfin", "goal": 1},
			{"t": "Bring Wick 2 holly and a winter root for a frost lure.", "do": "bring", "npc": "wick", "items": {"holly": 2, "winterroot": 1}, "give": {"bait_frostfin": 1},
				"lines": [["Wick", "So it showed itself to you. It doesn't, usually. Not to people who talk as much as you do."],
					["Wick", "Holly for the red, root for the cold. I'll bind them with something you don't need to know about."],
					["Wick", "Fish the ice hole before the thaw. It won't wait for spring."]]},
			{"t": "Fish the ice hole in winter with Wick's frost lure in your bag.", "do": "count", "key": "leg_frostfin", "goal": 1}],
		"reward": {"gold": 450, "friend": {"wick": 20},
			"text": "The Frostfin is mounted in your house. Its scales stay cold to the touch, even by the fire.", "fish": "frostfin",
			"free": "You let the Frostfin go. Things bite sooner in the millpond, and somebody's awake all winter."}},
	# Phase 5 (v0.50): two late storylines, each a new place inside an old one
	"vault": {"n": "The Guild Strongroom", "who": "pip", "sys": "Adventure", "hearts": 3, "day": 1, "need": "pip_vault_rumour",
		"blurb": "Pip's map ends at the old workings in the quarry. Somewhere behind the thing that sleeps there is the guild's lost strongroom.",
		"stages": [
			{"t": "Beat the Quarry Colossus, so there's a way past it.", "do": "flag", "flag": "land_quarry"},
			{"t": "Go through the old workings behind the Colossus's lair, in the quarry.", "do": "visit", "room": "vault"},
			{"t": "Restore the vault: the floor, the roof, then the strongroom door (gold and stone, at the vault).", "do": "count", "key": "vault_works", "live": "vault_works", "goal": 3},
			{"t": "Tell Pip the strongroom is open.", "do": "talk", "npc": "pip",
				"lines": [["Pip", "You opened it. You actually opened it. Thirty years of guildmasters said it was a story."],
					["Pip", "That chest held the guild's whole treasury once. It's yours now. Fill it with turnips if you like. I won't tell anyone."],
					["Pip", "And the old trial stone still stands. Once a week, if you want a fight, I'll set you one. I pay the winner. The guild always paid."]]}],
		"reward": {"friend": {"pip": 25}, "flag": "vault_done",
			"text": "The guild strongroom is yours: 60 more stacks of storage, and Pip's trial once a week if you want it (+500g a win)."}},
	"spring": {"n": "The Hot Spring", "who": "wick", "sys": "Animals", "hearts": 3, "day": 1,
		"blurb": "Wick says there's a hot spring under the Greenwood Glade, choked with stones since before anyone in the village was born.",
		"stages": [
			{"t": "Ask Wick about the hot spring.", "do": "talk", "npc": "wick",
				"lines": [["Wick", "There's warm water under the glade. You can feel it in winter: the snow never settles by the old stones."],
					["Wick", "My teacher took her goats there when they were poorly. Then a hard winter cracked the rocks, and the spring choked."],
					["Wick", "It wants lining again. Stone, a lot of it, and some coin for the lime. Bring me those and I'll do the rest."]]},
			{"t": "Bring Wick 50 stone and 500g to line the spring.", "do": "bring", "npc": "wick", "gold": 500, "stone": 50,
				"ask": "There are two ways to line a spring. Wick's got a drawing of one, and he remembers the other.", "pk": "spring", "alts": [
					{"id": "stone", "label": "Dressed stone", "gold": 500, "stone": 50, "lines": [["Wick", "Good, square stones. Brann's, by the look of them. Don't tell him I said they were good."], ["Wick", "Give me a day. Don't come and watch. I talk to the water while I work, and I'd rather nobody heard."]]},
					{"id": "reed", "label": "Reeds and clay, his teacher's way", "stone": 15, "items": {"reedmace": 3}, "lines": [["Wick", "She'd have checked it with her elbow. Like a bath. ...Yes. That's right. That's how it felt."], ["Wick", "It wants a day to take. I'll sit with it. I don't need to. I'd just like to."]],
						"work": {"do": "TREADING THE CLAY", "say": [["Wick", "Boots off. You have to be able to feel it. She was very firm about that."], ["Wick", "I used to do this bit holding on to a goat."], ["Wick", "Press the reeds in while it's soft. Heads up. They'll root. They're not dead, they're only waiting."]], "fin": "You're both grey to the knees. The water's coming up between your toes, and it's warm."}}],
				"lines": [["Wick", "Good, square stones. Brann's, by the look of them. Don't tell him I said they were good."],
					["Wick", "Give me a day. Don't come and watch. I talk to the water while I work and I'd rather nobody heard."]]},
			{"t": "Wick is opening the spring. Give it a day.", "do": "wait", "days": 1},
			{"t": "See the hot spring in the Greenwood Glade.", "do": "visit", "room": "glade"}],
		"reward": {"friend": {"wick": 20}, "flag": "hotspring",
			"text": "The hot spring is open in the Greenwood Glade: a bottle of warm water a day for one of your animals (+3 love), and a soak in the evenings that puts your energy back."}},
	# v0.52: Fenn's observatory, on the hill in Brookside
	"obs": {"n": "The Observatory", "who": "fenn", "sys": "Exploring", "hearts": 3, "day": 1, "need": "obs_seen",
		"blurb": "There's a locked observatory on the hill past the river, with Fenn's star map chalked on the door. Fenn has been hoping nobody would ask about it.",
		"stages": [
			{"t": "Ask Fenn about the observatory in Brookside.", "do": "talk", "npc": "fenn",
				"lines": [["Fenn", "You found it. Of course you found it. You find everything, it's very inconvenient for a man with secrets."],
					["Fenn", "My teacher built it. She said a valley that only looks down at its soil forgets there's anything above it."],
					["Fenn", "The dome's seized and half the glass is cracked. I've had the key for eleven years and not the nerve, or the money."]]},
			{"t": "Bring Fenn 800g and 40 stone to mend the dome.", "do": "bring", "npc": "fenn", "gold": 800, "stone": 40,
				"ask": "Fenn's got the ladder out. He's holding on to it, and he's not on it.", "pk": "dome", "alts": [
					{"id": "pay", "label": "Send Brann's lads up", "gold": 800, "stone": 40, "lines": [["Fenn", "That's... that's actually enough. Brann can do the stonework and I'll do the glass myself. I've been practising on jam jars."], ["Fenn", "Give me two days. Then come up after dark. Not before. The first look should be a proper one."]]},
					{"id": "climb", "label": "Go up it yourself", "gold": 300, "stone": 40, "lines": [["Fenn", "You're down. Good. I had my eyes shut from about the fourth rung."], ["Fenn", "I'll do the glass. I've been practising on jam jars. Give me two days, and then come up after dark. Not before. The first look should be a proper one."]],
						"work": {"do": "SETTING THE STONES", "say": [["Fenn", "I've got the ladder. I've got it. Don't look down, you'll see my face."], ["Fenn", "There ought to be a date up there, on the inside. She scratched it in with a nail."], ["Fenn", "It's there? What does it say? ...No. That's my birthday. That's not when she built it. That's my BIRTHDAY."]], "fin": "The last stone goes in. When you've climbed down, he's still holding the ladder."}}],
				"lines": [["Fenn", "That's... that's actually enough. Brann can do the stonework and I'll do the glass myself. I've been practising on jam jars."],
					["Fenn", "Give me two days. Then come up after dark. Not before. The first look should be a proper one."]]},
			{"t": "Fenn is mending the dome. Give it two days. Or lend Fenn a hand.", "do": "wait", "days": 2,
				"hand": {"npc": "fenn", "do": "PASSING UP THE GLASS", "say": [["Fenn", "That pane's called Dorothy. I've been practising on her. Both hands, please."], ["Fenn", "I've not looked. I've put a tea towel over the end of it, so I wouldn't."], ["Fenn", "If I drop this one, we'll say no more about it, and I'll move to the coast."]],
					"fin": "He doesn't drop it. The dome turns, all the way round, with a noise like somebody waking up. \"After dark,\" says Fenn. \"Not before.\""}},
			{"t": "Go into Fenn's observatory on the hill.", "do": "visit", "room": "observatory"},
			{"t": "Come back after dark (8pm to 4am) and look through the great telescope.", "do": "count", "key": "stargaze", "goal": 1}],
		"reward": {"friend": {"fenn": 25}, "flag": "obs_done",
			"text": "The observatory is open. One constellation stands highest each season: look at it through the great telescope and it goes into Fenn's catalogue."}},
	# v0.63: Lantern Quay. Odo let a lamp go out once. This is what he's been doing about it
	"seat": {"n": "The Empty Seat", "who": "odo", "sys": "The quay", "hearts": 3, "day": 10, "need": "lantern_lit",
		"blurb": "There's a boat up on trestles at Lantern Quay. Odo has been building her for years and won't say who for.",
		"stages": [
			{"t": "Ask Odo about the boat on the trestles.", "do": "talk", "npc": "odo",
				"lines": [["Odo", "You lit the lamp, so you'd better have the rest of it. The Marrow Lass came in on a night I'd let it go out."],
					["Odo", "Everybody got ashore. Tolly was last off her. He's not set foot in a boat since, and he's never once said why, because he knows I know."],
					["Odo", "So I've been building him another. Nine years. I can't get the last planks on. I run out of nerve before I run out of wood."],
					["Odo", "Mind you, I've also run out of wood."]]},
			{"t": "Bring Odo 6 driftwood and 300g for the last of the planking.", "do": "bring", "npc": "odo", "gold": 300, "items": {"driftwood": 6},
				"lines": [["Odo", "Tidal Cove driftwood. That's sea timber, that. It already knows how to float."],
					["Odo", "She'll want a sail. Marta's got a bolt of cloth she thinks I haven't seen."]]},
			{"t": "Ask Marta about sailcloth.", "do": "talk", "npc": "marta",
				"lines": [["Marta", "He thinks I haven't seen him looking at it. I cut it to size two winters ago."],
					["Marta", "Take it. Tell him it was going spare. And tell him the red stripe's not negotiable."]]},
			{"t": "Odo is rigging her. Give him two days. Or lend Odo a hand.", "do": "wait", "days": 2,
				"hand": {"npc": "odo", "do": "HAULING THE LINES", "say": [["Odo", "Haul. And hold. You've done this before. No? Well. You pull like you mean it."], ["Odo", "He used to sing, for this bit. Tolly. Terrible voice. You could've caulked a boat with it."], ["Odo", "I've put two cushions in. I had two cushions. That's all that is."]],
					"fin": "The red stripe goes up the mast and fills. Odo looks at it for so long that you make the last rope off yourself."}},
			{"t": "Tell Tolly there's a seat in a boat with his name on it.", "do": "talk", "npc": "tolly",
				"lines": [["Tolly", "No."], ["Tolly", "...Is it on the left? I always sat on the left."],
					["Tolly", "I'm not saying I'll get in. I'm saying I'll come and look at the seat."],
					["Tolly", "After dark. If I'm going to make a fool of myself I'll do it by lamplight."]]},
			{"t": "Go to the boat at Lantern Quay after dark (7pm to midnight).", "do": "count", "key": "seat_night", "goal": 1}],
		"reward": {"friend": {"odo": 25, "tolly": 25}, "flag": "lass_afloat",
			"text": "The Second Chance is afloat at Lantern Quay. On fair days she goes out at dusk, and there's room for you."}},
	# ---- v1.1: what comes after
	"skerry": {"n": "The Long Way Round", "who": "tolly", "sys": "The boat", "hearts": 4, "day": 10, "need": "lass_afloat",
		"blurb": "There's somewhere I've not been. It's twenty minutes in a boat. It's taken me nine years so far.",
		"stages": [
			{"t": "Ask Tolly where he wants to go.", "do": "talk", "npc": "tolly",
				"lines": [["Tolly", "There's a rock, out past the point. The Skerry. It's what she hit."],
					["Tolly", "When the tide had her, it left a few bits up there. Her bell's one of them. I used to hear it, on a north wind. I used to put my head under the pillow."],
					["Tolly", "I'd like to go and see it. I'd like to not go on my own. And I'd like a light on the bow you could read by, because I'm not doing that twice."]]},
			{"t": "Bring Tolly 2 lampglass and 3 driftwood for a bow lamp.", "do": "bring", "npc": "tolly", "items": {"lampglass": 2, "driftwood": 3},
				"lines": [["Tolly", "Where did you get this? No. Don't tell me. Look at it, it's lit up and there's nothing in it yet."], ["Tolly", "I'll have it on her by tomorrow. Go and tell Odo. I've tried twice, and I ended up talking about rope."]]},
			{"t": "Tell Odo that Tolly wants to go to the Skerry.", "do": "talk", "npc": "odo",
				"lines": [["Odo", "He said that? He said it out loud?"], ["Odo", "I've got the chart. I've had it in my inside pocket since the week I started her. I thought, if he ever asks, I don't want to be the one who has to go and look for it."],
					["Odo", "First fair night. You sit in the middle. He likes the left."]]},
			{"t": "Take the boat from Lantern Quay out to the Skerry (fair days, 5pm to 9pm), and ring the bell.", "do": "count", "key": "skerry_bell", "goal": 1}],
		"reward": {"friend": {"tolly": 25, "odo": 20}, "flag": "skerry_open",
			"text": "The boat goes out to the Skerry whenever you ask. The bell's still there. They decided it was where it lived."}},
	"rota": {"n": "The Last Name on the Rota", "who": "brann", "sys": "The beacon", "hearts": 4, "day": 10, "need": "ridge_seen",
		"blurb": "You've been up to the beacon. Is there still a basket on it? ...Sit down a minute.",
		"stages": [
			{"t": "Hear Brann out.", "do": "talk", "npc": "brann",
				"lines": [["Brann", "My dad made that basket. He was keeper. Him and four others, turn about."], ["Brann", "The night of the Calling it was his turn, and he wasn't up there. He was down here, because I'd just been born."],
					["Brann", "He never said. I found it in the forge book. He'd written the date, and 'beacon dark', and my name, all on the one line."], ["Brann", "There's a logbook up in the bothy. I'd like to know what the others put."]]},
			{"t": "Read the logbook in the bothy on Highland Ridge.", "do": "count", "key": "rota_log", "goal": 1},
			{"t": "Tell Brann what the logbook says.", "do": "talk", "npc": "brann",
				"lines": [["", "You tell him. The page for that night has four names on it, all in different hands. They'd gone up in his place, all of them, one after another, and put him down as present."],
					["Brann", "..."], ["Brann", "All four."], ["Brann", "Right. That basket wants doing again, and it wants doing properly. Bring me the silver."]]},
			{"t": "Bring Brann 4 skysilver and 6 ore.", "do": "bring", "npc": "brann", "ore": 6, "items": {"skysilver": 4},
				"work": {"do": "FINDING THE NOTE", "say": [["Brann", "It's no use looking at it. You've to listen. Hit it there."], ["Brann", "Flat. Hear that? It's sulking. Again, nearer the rim."], ["Brann", "Closer. He used to say it'd tell you when it was happy. I thought he was having me on."]], "fin": "It rings. It goes on ringing after you've both stopped. Brann doesn't put his hand on it to quiet it, the way he usually would."},
				"lines": [["Brann", "It sings when you hit it. Hear that? He'd have liked that."], ["Brann", "Two days. Don't help."]]},
			{"t": "Brann is at the forge. Give him two days.", "do": "wait", "days": 2},
			{"t": "See what Brann's made.", "do": "talk", "npc": "brann",
				"lines": [["Brann", "I've put all their names round the rim, on the inside, where the fire goes. Nobody'll ever see it."], ["Brann", "I've put his first."]]}],
		"reward": {"friend": {"brann": 30, "ashe": 10}, "flag": "rota_done",
			"text": "The High Beacon has its basket back. When the valley comes to light it, the skysilver's already in."}},
	"lilies": {"n": "Something That Opens at Night", "who": "wick", "sys": "The Hollow", "hearts": 4, "day": 10, "need": "hollow_seen",
		"blurb": "Can I ask you something? It's not medical. Well, it's a bit medical. It's about me.",
		"stages": [
			{"t": "Ask Wick what's wrong.", "do": "talk", "npc": "wick",
				"lines": [["Wick", "I'm frightened of the dark. I'm the healer. People come and get me in the middle of the night, and I go, and I sing the whole way so nothing can creep up on me."],
					["Wick", "And there's a flower I've wanted to see since I was nine, and it only opens at night, and it only grows in a drowned temple. Of course it does."], ["Wick", "I'm going to go. I'm going to need to eat something first."]]},
			{"t": "Bring Wick 4 watercress from Sunken Hollow, for courage.", "do": "bring", "npc": "wick", "items": {"watercress": 4},
				"lines": [["Wick", "It's not for courage. It's for soup. The soup's for courage."], ["Wick", "I'll go down by the fen while it's still light and I'll wait by the lamps. If I'm not there, I'm behind something. Please come and find me."]]},
			{"t": "Meet Wick in the court at Sunken Hollow after dark (7pm or later).", "do": "count", "key": "wick_night", "goal": 1}],
		"reward": {"friend": {"wick": 30}, "flag": "lilies_done", "gold": 0,
			"text": "Wick has a moon lily in a jar on the sill. It opens at about ten. He's usually still up."}},
	"names": {"n": "Everybody Accounted For", "who": "pip", "sys": "The guild", "hearts": 3, "day": 10, "need": "ending",
		"blurb": "I've got a ledger with a line under it and nowhere to put it. That's a thing that needs a stone, that.",
		"stages": [
			{"t": "Hear what Pip has in mind.", "do": "talk", "npc": "pip",
				"lines": [["Pip", "Everybody the Calling took. Two hundred and six of them, and every one's crossed out now, because they came up the stair past us and I counted them."], ["Pip", "And I thought, you don't put that in a drawer."],
					["Pip", "A stone, down at the Landing. Not a sad one. More of a register. 'All present.'"]]},
			{"t": "Bring Pip 40 stone and 5 ore.", "do": "bring", "npc": "pip", "stone": 40, "ore": 5,
				"lines": [["Pip", "That'll do it. Brann'll cut it. He's offered. He offered by picking up a chisel."], ["Pip", "I need Fenn, for the spelling. Will you ask? If I ask, he'll want to show me a pot."]]},
			{"t": "Ask Fenn to check the names.", "do": "talk", "npc": "fenn",
				"lines": [["Fenn", "Two hundred and six. Yes. I've got them all. I've had them all for years. I used to read them out sometimes, when there was nobody in, so that somebody had."], ["Fenn", "I'll take it round myself. Tell him I shan't mention any pots."]]},
			{"t": "The stone is being cut. Give them two days. Or lend Brann a hand.", "do": "wait", "days": 2,
				"hand": {"npc": "brann", "do": "CUTTING THE LETTERS", "say": [["Brann", "Follow the chalk. If you slip, it's a comma."], ["Brann", "Fenn reads them out. I cut. He's not made a joke since the P's."], ["Brann", "You do this one. It's only short."]],
					"fin": "It says WIL. You take your time over it. Brann blows the dust out of the letters, and goes on to the next."}},
			{"t": "Read the stone at Delvers' Landing.", "do": "count", "key": "names_read", "goal": 1}],
		"reward": {"friend": {"pip": 25, "fenn": 15}, "flag": "names_done",
			"text": "There's a stone at Delvers' Landing with two hundred and six names on it, and along the bottom there's what you asked for."}},
	"eighth": {"n": "The Eighth Stone", "who": "wren", "sys": "The standing stones", "hearts": 3, "day": 8, "need": "stones_found",
		"blurb": "You've been to the standing stones. Did you notice there's a gap? The bees have. They won't fly through it. They go round.",
		"stages": [
			{"t": "Hear Wren out about the standing stones.", "do": "talk", "npc": "wren",
				"lines": [["Wren", "Seven stones, evenly set, and then one place with nothing in it. I put a hive there once, to be helpful. They'd moved it by morning. Bees! I found it in the hedge."],
					["Wren", "My grandmother said the eighth was never brought. They cut it, up at the quarry, and then there was the bad winter, and nobody was left who knew what it was for."],
					["Wren", "If it was cut, it's still up there. You can't lose a thing that size. You can only stop looking for it."]]},
			{"t": "Find where the stones were cut. High in the Old Quarry (over Brann's bridge, off the mountain pass), behind a fallen block.", "do": "flag", "flag": "carver_open"},
			{"t": "The eighth stone was never finished. Finish it at the banker bench in the Old Quarry: 3 good taps out of 5.", "do": "flag", "flag": "eighth_cut"},
			{"t": "Ask Garrick, the quarry foreman, to have it hauled to Brookside (8am to 6pm).", "do": "flag", "flag": "eighth_haul"},
			{"t": "Eight men, two horses and the long way round. Give them a day. Or lend Garrick a hand.", "do": "wait", "days": 1,
				"hand": {"npc": "garrick", "do": "ON THE ROPES", "say": [["Garrick", "On three. Not on two, Dennis."], ["Garrick", "My lads say the horses went quiet, coming past the ring. I said, it's you lot that wants to go quiet."], ["Garrick", "Bit left. Bit more. That's her."]],
					"fin": "It goes into the ground as if the hole had been waiting. Nobody says anything clever. One of the horses sits down."}},
			{"t": "Go to the standing stones in Brookside after dark (7pm or later).", "do": "count", "key": "eighth_night", "goal": 1}],
		"reward": {"friend": {"wren": 30, "brann": 10}, "flag": "eighth_done",
			"text": "Garrick cuts a wheel with eight spokes by your peg in the lodge: the masons' mark. Every quarry face gives you one more stone. And the ring's warm at night now."}},
	# v2.9: the Hartwood. A temple with one wall left off on purpose, and who it was left off for
	"hart": {"n": "The Side They Left Open", "who": "bree", "sys": "The Hartwood", "hearts": 2, "day": 4, "need": "hart_seen",
		"blurb": "You've been up the drovers' road! Did you see them? Did they see you? ...They always see you first. That's all right, that's how it starts.",
		"stages": [
			{"t": "Ask Bree about the deer.", "do": "talk", "npc": "bree",
				"lines": [["Bree", "There's a temple up there with a wall missing. Everybody says it fell down. It didn't. I've looked. There's no stones."],
					["Bree", "I think they built it like that. I think somebody said, 'where's the door?', and somebody else said, 'it's for the deer, they won't use a door.'"],
					["Bree", "My mam used to say there's a white one. You can't look for him. You have to get good at the ordinary ones first. Here, have a notebook, I've got nine."],
					["Bree", "Go slow. Stand in the long grass. If they look at you, be a tree."]]},
			{"t": "Take 5 notes on wild animals. Creep up, stand in long grass, and watch them while they're busy.", "do": "count", "key": "notes", "live": "notes_n", "goal": 5},
			{"t": "Show Bree your notes.", "do": "talk", "npc": "bree",
				"lines": [["Bree", "'Goes in backwards.' He does! He does do that! I thought it was just me who'd seen that!"],
					["", "She reads all of it, twice, with her finger under the words."],
					["Bree", "Right. You're good enough. These were my mam's. They're soft underneath, look, you can feel every twig. Don't thank me, I'll cry on them and they'll shrink."],
					["Bree", "He comes to the steps when the light's going, or when it's coming. Walk behind him. Don't run. If you scare him he'll come back round, he's not proud."]], "flag": "soft_boots"},
			{"t": "Go to the ruined temple in the Hartwood at dusk (5pm to 9pm) or dawn (5am to 8am), and follow the white hart without frightening him.", "do": "flag", "flag": "hart_followed"},
			{"t": "Go down through the ivy, under the temple.", "do": "visit", "room": "harthall"},
			{"t": "Tell Bree what's under there.", "do": "talk", "npc": "bree",
				"lines": [["", "You tell her about the hall. The straw, trodden flat. The warm place in the middle of it."],
					["Bree", "They're still using it."], ["Bree", "All this time. Everybody thought it was a ruin. It's not a ruin, it's just that nobody's asked the people who live there."],
					["Bree", "I'm going to go home and hug a cow."]]}],
		"reward": {"friend": {"bree": 30, "wren": 10}, "flag": "hart_done",
			"text": "The basin in the hart's hall is yours to drink from, once a day. The nine niches are for the nine kinds you've watched all the way through."}},
	# v3.2: the first bell, that Lower Town lost in the river. How you find it (by ear, after dark) is in world_town
	"bell": {"n": "Listen for the Other", "who": "fenn", "sys": "Lower Town", "hearts": 2, "day": 6, "need": "bell_rung",
		"blurb": "You rang it. The Bell House! I heard it from here, I dropped a pot. It was an empty pot. Listen: do YOU know what year they lost the first one?",
		"stages": [
			{"t": "Ask Fenn about the first bell.", "do": "talk", "npc": "fenn",
				"lines": [["Fenn", "There were two bells. They lost the first in the river, bringing it over the ford, and they had to send away for another. I've got the bill. I've got the bill for BOTH."],
					["Fenn", "What I haven't got is the year. I've asked everybody. They go quiet, and then they ask if I've eaten."],
					["Fenn", "It's cut in the stone by the door. LISTEN FOR THE OTHER. I thought it was a motto. What if it's instructions?"],
					["Fenn", "One bell will set off another, if they were cast to match. You'd never hear it by day. Ring ours after dark, and then go and stand by the river."]]},
			{"t": "After dark (from 7pm), ring the bell in Lower Town. Then walk the river and listen: it's louder the closer you get.", "do": "flag", "flag": "bell_found"},
			{"t": "Tell Tolly there's a bell in the river. Take him 200g for rope and chain.", "do": "bring", "npc": "tolly", "gold": 200,
				"ask": "Tolly wants about sixty foot of something that won't break.", "pk": "rope", "alts": [
					{"id": "buy", "label": "Rope and chain, from the quay", "gold": 200, "lines": [["Tolly", "Under the town wall? I've been down there. I've been down there for a BOOT. I thought it was a rock. I stood on it."], ["Tolly", "I'll get a chain on her tonight. Then it's just pulling, and I know who's good at pulling. Come tomorrow, in the light, and bring your gloves."]]},
					{"id": "plait", "label": "Plait it, out of what's in the shack", "lines": [["Tolly", "Under the town wall, though! I've been down there for a BOOT. I stood on it."], ["Tolly", "That'll hold. That'd hold a house. I'll get it round her tonight. Come tomorrow, in the light, and bring your gloves."]],
						"work": {"do": "PLAITING THE ROPE", "say": [["Tolly", "Over, under, and swear. You don't have to swear. It helps."], ["Tolly", "That blue bit's off the Marrow Lass. No, put it in. It was a good rope. It wasn't the rope's fault."], ["Tolly", "Pull that end. Pull it! There. That's three ropes that couldn't, and now it's one that can."]], "fin": "It's sixty foot long and six different colours. Tolly coils it up as if it were a cat."}}],
				"lines": [["Tolly", "Under the town wall? I've been down there. I've been down there for a BOOT. I thought it was a rock. I stood on it."],
					["Tolly", "I'll get a chain on her tonight. Then it's just pulling, and I know who's good at pulling. Come tomorrow, in the light, and bring your gloves."]]},
			{"t": "Tolly's getting a chain on it. Give him the night.", "do": "wait", "days": 1},
			{"t": "Meet Tolly on the east bank of the river, just south of the town wall, by day (8am to 6pm).", "do": "flag", "flag": "bell_up"},
			{"t": "Elder Ashe wasn't there. Go and see him.", "do": "talk", "npc": "ashe",
				"lines": [["Elder Ashe", "You've got it on the bank. I saw. I went home the long way."],
					["Elder Ashe", "There were nine of us on the ropes. I was the smallest, so they put me at the back, where it wouldn't matter. It was February, and I'd come out without my gloves."],
					["Elder Ashe", "I let go. That's all it was. Nobody shouted at me. I kept waiting for somebody to shout."],
					["Elder Ashe", "They said, don't talk about what year it was in front of the boy. And then they got old, and they passed it on, and they left out why. So now nobody will tell Fenn, and not one of them knows the reason."],
					["", "He looks at his hands for a bit."],
					["Elder Ashe", "It was the year of the flood. I was eight. No, don't you tell him. I'll tell him. I'll go now, before I think about it."]]},
			{"t": "Take Brann 6 ore and 10 stone, to hang the bell again.", "do": "bring", "npc": "brann", "ore": 6, "stone": 10,
				"lines": [["Brann", "All that time in a river, and there's not a crack in it. Whoever cast that could cast."],
					["Brann", "It's not going in the Bell House. There's only the one hook. And the stone says what it says. It wants to be by the water, where you'd have to listen for it."],
					["Brann", "Ashe came by. He wants to do the rope himself. I've told him he can hold it as long as he likes."]]},
			{"t": "Brann's hanging the bell by the lower bridge. Give it a day. Or lend Brann a hand.", "do": "wait", "days": 1,
				"hand": {"npc": "brann", "do": "ON THE PULLEY", "say": [["Brann", "Take the weight. Slowly. She's waited this long."], ["Brann", "Ashe is doing the rope. He's tied it four times. Let him."], ["Brann", "Don't let it ring. Hand flat on it. Not yet. That's for tonight."]],
					"fin": "It hangs. You can feel it wanting to, all the way up your arm. Ashe says he'll just stay and see to the knot."}},
			{"t": "Ring the bell in Lower Town, and listen.", "do": "flag", "flag": "bell_answered"}],
		"reward": {"friend": {"fenn": 20, "ashe": 20, "tolly": 10}, "flag": "bell_home",
			"text": "The first bell hangs by the lower bridge. Ring the Bell House, once a day, and the other one answers, and everybody stops to listen (+1 friendship with everyone)."}},
	# v3.4: the lamp road through the Hollow Fen (world_fen.gd)
	"lamps": {"n": "Keep to the Lamps", "who": "odo", "sys": "The Hollow Fen", "hearts": 2, "day": 6, "need": "fen_seen",
		"blurb": "You've been in the fen. There's peat on your boots, and it's not farm peat. Is it still lit? The one by the way in?",
		"stages": [
			{"t": "Ask Odo about the lamp in the fen.", "do": "talk", "npc": "odo",
				"lines": [["Odo the Harbour Master", "My grandad kept that road. Seven lamps, and a big one in the tower. He'd punt over of an evening with a light in his hand and he'd be back for his tea."],
					["Odo the Harbour Master", "Then he got old, and they said they'd send somebody. That's all that happened. They said they'd send somebody."],
					["Odo the Harbour Master", "The first lamp never went out. He used to say it was waiting for him to finish his round. I don't go in there. I'm fine with the sea."],
					["Odo the Harbour Master", "If you were going anyway. You take a light off that one and you WALK it to the next. Don't run. He was very firm about that."]]},
			{"t": "Light the six dead lamps in the Hollow Fen. Carry a light from one that's lit, and go slowly.", "do": "count", "key": "fen_lamps", "live": "fen_lamps", "goal": 6},
			{"t": "Carry one last light up to the tower, in the north-west of the fen.", "do": "flag", "flag": "fen_house"},
			{"t": "Tell Odo it's lit.", "do": "talk", "npc": "odo",
				"lines": [["Odo the Harbour Master", "I know. I was on the end of the pier. There's a light up behind the mountain that wasn't there yesterday, and I thought, that's a star, and then I thought, no it isn't."],
					["", "He's got his hat in his hands. He looks at the inside of it."],
					["Odo the Harbour Master", "I had it on my chart, you know. All these years. \"Fen Light, not showing.\" I never could rub it out."],
					["Odo the Harbour Master", "His punt's still in there. I'll come and see to her. I'll come tomorrow. Would you come with me? Only as far as the first lamp."]]},
			{"t": "Bring Odo 4 driftwood and 6 stone, for the punt.", "do": "bring", "npc": "odo", "items": {"driftwood": 4}, "stone": 6,
				"lines": [["Odo the Harbour Master", "That's her patched. The stone's for ballast. There was a newt. I've moved him. He's in a bucket with a view."],
					["Odo the Harbour Master", "I got as far as the second lamp, in the end. It's nice in there. Nobody told me it was nice."]]}],
		"reward": {"friend": {"odo": 30}, "flag": "fen_punt",
			"text": "The punt's afloat: it'll take you straight between the way into the fen and the lamp house. Once a day, take a light from the great lamp, and you'll see further in the Descent and the mines till you sleep."}},
	# v4.1: autumn and winter have one each. Played in world_year.gd
	"wood": {"n": "Seven Loads", "who": "brann", "sys": "The village", "hearts": 2, "day": 1, "se": 2,
		"blurb": "Did you hear it go? About four this morning. I thought it was the roof.",
		"stages": [
			{"t": "Ask Brann what came down in the night.", "do": "talk", "npc": "brann",
				"lines": [["Brann the Smith", "The oak. The one up past the healer's, by the river. It'd been leaning since I was a lad. I think it just got tired."],
					["Brann the Smith", "Nobody's got their wood in. I've asked. They all say \"nearly\". Nearly's what people say when they're cold and they don't want to be a bother."],
					["Brann the Smith", "So. There's a tree on the ground, and there's winter. I've sharpened your axe. I did it while you were talking."]]},
			{"t": "Split the fallen oak, on the green east of the healer's.", "do": "flag", "flag": "oak_split"},
			{"t": "Call everybody to the woodpile, where the oak came down.", "do": "flag", "flag": "wood_shared"}],
		"reward": {"text": "Everybody's got wood in. When it's winter, two of them'll be living at somebody else's. Knock and see how it's going."}},
	"tales": {"n": "A Story a Night", "who": "ashe", "sys": "The Last Lamp", "hearts": 1, "day": 1, "se": 3,
		"blurb": "We used to do something in the winters. I'd forgotten we'd stopped.",
		"stages": [
			{"t": "Ask Ashe what they used to do in the winters.", "do": "talk", "npc": "ashe",
				"lines": [["Elder Ashe", "Stories. Down at the Lamp, after supper, one a night. Everybody had one, and everybody'd heard it. That was the point of it."],
					["Elder Ashe", "It stopped after the Calling. There was only the one story anybody could think of."],
					["Elder Ashe", "Nell's going to start it up again. I've told her I'm not coming. So I'll see you there. After six."]]},
			{"t": "Sit by the fire at the Last Lamp, after 6pm. One story a night.", "do": "count", "key": "tales", "goal": 11}],
		"reward": {"text": "The lamp over the fire's lit, and there's a chair that's yours: sit in it once a day for 25 energy."}},
	# v1.6: Marta's sister went east with the salt eleven years ago, over the price of a sack of flour
	"price": {"n": "A Price Agreed", "who": "marta", "sys": "The Saltmarket", "hearts": 3, "day": 10, "need": "waste_seen",
		"blurb": "You've been out on the Salt Road. You've sand in your cuffs. Did you... no. Never mind. Did you see anybody?",
		"stages": [
			{"t": "Ask Marta who she's asking about.", "do": "talk", "npc": "marta",
				"lines": [["Marta", "My sister. Sefa. We had the shop between us. A man came in one bad winter who couldn't pay for flour, and I said half price, and she said give it him, and we had words."],
					["Marta", "Eleven years. It was one sack of flour. We were on the same side, near enough. That's what makes it so stupid."],
					["Marta", "She went out east with the salt carts. If she's anywhere, she's somewhere hot, telling people what to do."]]},
			{"t": "Find Sefa in the Great Dome, in the Amber Waste (the Salt Road, east end of Brookside).", "do": "flag", "flag": "sefa_told"},
			{"t": "Sefa says she'll talk to somebody who's made something. Blow a good piece at her bench (2 sunglass, 3 good breaths out of 5).", "do": "flag", "flag": "blown_any"},
			{"t": "Show Sefa what you made.", "do": "flag", "flag": "sefa_pan"},
			{"t": "Take the brass pan to Marta.", "do": "talk", "npc": "marta",
				"lines": [["Marta", "That's off the shop scales. I've had one pan for eleven years. I've been weighing things with a saucer."],
					["Marta", "She could have thrown it in a dune. She's kept it polished. Oh, the great daft..."],
					["Marta", "Right. I'm not going empty-handed. She was always one for dates. Four, so it comes out even. She'll check."]]},
			{"t": "Bring Marta 4 dates from the Amber Waste.", "do": "bring", "npc": "marta", "items": {"date": 4},
				"lines": [["Marta", "Two each. There. I've closed early twice in my life, and this is the second."],
					["Marta", "I'll go as far as the end of the road. The gate, where the sand starts. If she wants to come the other half, that's up to her. You'll come, won't you? Stand near the back."]]},
			{"t": "Go to the Salt Road gate in Brookside of an evening (5pm to 10pm).", "do": "count", "key": "price_eve", "goal": 1}],
		"reward": {"friend": {"marta": 30}, "flag": "price_done",
			"text": "The scales in Marta's shop have two pans. Idra puts out a fourth swap for you every day at the Saltmarket, and Sefa's sent a rug: it's on your build list."}},
	# v1.6: whose boat it is, under the sheet in the old boathouse. T.B. is Tolly, and he only had to carve it once
	"sheet": {"n": "Under the Sheet", "who": "tolly", "sys": "The boathouse", "hearts": 5, "day": 12, "need": "boathouse_seen",
		"blurb": "You've been looking through the boards at the boathouse. It's all right. I would. I'll tell you what's in there, if you like.",
		"stages": [
			{"t": "Ask Tolly what's in the boathouse.", "do": "talk", "npc": "tolly",
				"lines": [["Tolly", "T.B. That's me. It's my lad as well. Tom. I thought, that's handy, I'll only have to carve it the once."],
					["Tolly", "I built him a boat. She was nearly done when he took the fever. He was six. It was February. There wasn't a wave in it. People always think it was the sea."],
					["Tolly", "I put the sheet over her and I nailed the doors. Eleven nails. I counted, so I'd know what it would take."],
					["Tolly", "I'd like them out. I don't think I can do it. I think I could stand it if they were out already."]]},
			{"t": "Draw the eleven nails from the old boathouse door, in Brookside.", "do": "flag", "flag": "bh_open"},
			{"t": "Go in, and look under the sheet.", "do": "flag", "flag": "tom_boat"},
			{"t": "Tell Tolly she's all right.", "do": "talk", "npc": "tolly",
				"lines": [["Tolly", "Is she dry? She'll have opened up. They do, if nobody wets them. She'll want caulking."],
					["Tolly", "What did you say? Paint, inside, up under the seat? I never painted under the seat."],
					["Tolly", "He was in there with me every day that winter, till he wasn't. He'd be lying in the bottom of her. He said she had a name and he'd not tell me till she was afloat."],
					["Tolly", "Don't you tell me either. I'll wait."]]},
			{"t": "Bring Tolly 3 driftwood and 2 lampglass, to make her tight and give her a light.", "do": "bring", "npc": "tolly", "items": {"driftwood": 3, "lampglass": 2},
				"lines": [["Tolly", "That'll do her. I've got the pitch on. The whole shack stinks of it. It's wonderful."],
					["Tolly", "Give me a day. Then come first thing, before anybody's about. Odo's coming. I didn't ask him. He just said, 'What time?'"]]},
			{"t": "Tolly's caulking her. Give him a day. Or lend Tolly a hand.", "do": "wait", "days": 1,
				"hand": {"npc": "tolly", "do": "CAULKING THE SEAMS", "say": [["Tolly", "Push it in till it squeaks. That's how he used to do it. He'd do the squeak himself, if it didn't."], ["Tolly", "I thought it'd be worse, this. Being in here."], ["Tolly", "There. You missed a bit. No, leave it. He always missed a bit."]],
					"fin": "She's tight. Tolly wipes his hands on his trousers, and then on yours. \"First thing,\" he says. \"Before anybody's about.\""}},
			{"t": "Be at the old boathouse first thing (5am to 10am).", "do": "count", "key": "tom_launch", "goal": 1}],
		"reward": {"friend": {"tolly": 30, "odo": 10}, "flag": "tom_done",
			"text": "The boathouse is open, and Tolly says to use it. There's always a tin of bait on the bench: a bite comes quicker for the day. And he's told you where to look: a slightly wider catch zone, for good."}},
}
const ORDER := ["seed", "stray", "quarry", "mirror", "leg_dawn", "leg_lion", "leg_queen", "leg_frost", "vault", "spring", "obs", "seat", "skerry", "rota", "lilies", "names", "eighth", "price", "sheet", "hart", "bell", "lamps", "wood", "tales"]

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
	if d.has("se") and G.season() != int(d.se): return false
	if d.has("need") and not G.flag_get(String(d.need)): return false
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
	return "Storyline complete: %s. %s" % [STORIES[id].n, done_text(id)]

# (a legend you let go isn't on your wall)
func done_text(id: String) -> String:
	var rw: Dictionary = STORIES[id].reward
	return String(rw.free) if rw.has("free") and G.flag_get("freed_" + String(rw.fish)) else String(rw.text)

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
			if not news.filter(func(n): return String(n).ends_with("a new storyline is waiting.")).is_empty(): break      # v4.1: one a morning. In the second week there were four at once
			told[id] = true
			var d: Dictionary = STORIES[id]
			G.s.mail.append({"who": String(G.NPCS[d.who].n), "text": "Could you come and see me when you've a minute? There's something I'd like your help with. (New storyline: %s. Check your journal.)" % d.n})
			news.append("A letter from %s: a new storyline is waiting." % String(G.NPCS[d.who].n).split(" ")[0])
	G.s["story_told"] = told
	for line in refresh(): news.append(line)

# ---------------------------------------------------------------- villagers
# what this villager has for you right now: an offer to start, or a stage that's theirs to close
func npc_option(npc: String) -> Dictionary:
	var lend := {}
	for id in ORDER:
		var d: Dictionary = STORIES[id]
		if status(id) == "ready" and String(d.who) == npc:
			return {"id": id, "label": "Story: %s  (new)" % d.n}
		var sg := stage(id)
		if sg.has("hand") and String(sg.hand.npc) == npc: lend = {"id": id, "label": "Story: lend a hand"}      # only if they've nothing else to say
		if sg.is_empty() or String(sg.get("npc", "")) != npc: continue
		if String(sg.do) == "talk": return {"id": id, "label": "Story: %s" % d.n}
		if String(sg.do) == "bring": return {"id": id, "label": "Story: hand over %s" % bring_text(sg) if not sg.has("alts") else "Story: %s" % d.n}
	return lend

func bring_text(sg: Dictionary) -> String:
	var parts: Array = []
	if int(sg.get("gold", 0)) > 0: parts.append("%dg" % int(sg.gold))
	if int(sg.get("ore", 0)) > 0: parts.append("%d ore" % int(sg.ore))
	if int(sg.get("stone", 0)) > 0: parts.append("%d stone" % int(sg.stone))
	for it in sg.get("items", {}): parts.append("%d %s" % [int(sg.items[it]), G.item_name(String(it)).to_lower()])
	return ", ".join(parts)

func can_bring(sg: Dictionary) -> bool:
	if int(G.s.gold) < int(sg.get("gold", 0)): return false
	if int(G.s.ore) < int(sg.get("ore", 0)): return false
	if G.stone() < int(sg.get("stone", 0)): return false
	for it in sg.get("items", {}):
		if G.crops_of(String(it)) < int(sg.items[it]): return false
	return true

# runs the villager side of a storyline: returns {"lines": [[who, text]...], "toast": String}
func npc_act(npc: String, id: String, alt: int = -1) -> Dictionary:      # alt: which of the stage's `alts`, two ways to pay for a thing
	var d: Dictionary = STORIES[id]
	if status(id) == "ready":
		start(id)
		refresh()   # a first stage that's already met (a flag you hold) moves straight on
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
		if alt >= 0: sg = (sg.alts as Array)[alt]
		if not can_bring(sg):
			return {"lines": [[String(G.NPCS[npc].n), "Not yet. I'll need %s." % bring_text(sg)]], "toast": ""}
		G.s.gold = int(G.s.gold) - int(sg.get("gold", 0))
		G.s.ore = int(G.s.ore) - int(sg.get("ore", 0))
		if int(sg.get("stone", 0)) > 0: G.stone_take(int(sg.stone))
		for it in sg.get("items", {}): G.inv_take("crops", String(it), int(sg.items[it]))
		for gv in sg.get("give", {}): G.inv_add("crops", String(gv), int(sg.give[gv]))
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
			"done": done.append({"id": id, "n": d.n, "sys": d.sys, "t": done_text(id)})
			"locked":
				var need := "Get to know %s (%d heart%s)." % [String(G.NPCS[d.who].n), int(d.hearts), "" if int(d.hearts) == 1 else "s"]
				if d.has("need") and not G.flag_get(String(d.need)): need = "Finish %s first." % String(STORIES[String(d.need).replace("_done", "")].n) if STORIES.has(String(d.need).replace("_done", "")) else need
				elif d.has("se") and G.hearts(String(d.who)) >= int(d.hearts): need = "%s will ask you in %s." % [String(G.NPCS[d.who].n), String(G.SEASONS[int(d.se)]).to_lower()]
				ready.append({"id": id, "n": "???", "sys": d.sys, "t": need, "locked": true})
	return {"active": act, "ready": ready, "done": done}
