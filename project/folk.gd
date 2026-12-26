extends Node
# Fk: what the villagers say, and what they do together (v0.62). An autoload: words and rules only. Walking and
# drawing are in world_core.gd ("npc helpers") and world_folk.gd.
#
#   LINES    id -> [[tags, text], ...]. Every tag must hold for a line to be said (see `holds`). "" is always true.
#            `talk` picks what fits today, what you haven't heard first, so nothing repeats until it has to.
#   NEWS     tags that mean "something has happened": said once, before anything else
#   CHATS    what two villagers say to each other when you're near enough to overhear
#   GATHER   the week's gatherings, by day of the week
# Tags: spring summer autumn winter | rain storm snow clear | morning evening night | h2 h4 h6 h8 (hearts, at least)
#       work home out gather | after (the last lamp has been lit) | fest (a festival day) | and the NEWS tags

const SE := ["spring", "summer", "autumn", "winter"]
const NEWS := ["beaten", "thorn", "cove", "boat", "lamp", "shells", "obs", "vault", "book", "wed", "pet", "bigfarm", "deep10", "deep20",
	"ending", "who_me", "who_ashe", "who_dani", "who_all", "ridge", "hollow", "hart", "hall", "line", "beacon", "works", "skerry", "vow", "bell", "fen", "acre", "wood", "tales", "wnight"]

func holds(tag: String, id: String, where: String) -> bool:
	match tag:
		"": return true
		"spring", "summer", "autumn", "winter": return SE[G.season()] == tag
		"clear": return int(G.s.get("wx", 0)) == 0
		"rain": return int(G.s.get("wx", 0)) == 1
		"storm": return int(G.s.get("wx", 0)) == 2
		"snow": return int(G.s.get("wx", 0)) == 3
		"morning": return float(G.s.time) < 11.0 and float(G.s.time) >= 5.0
		"evening": return float(G.s.time) >= 17.0
		"h2", "h4", "h6", "h8": return G.hearts(id) >= int(tag.substr(1))
		"work", "home", "out", "gather", "inn": return where == tag
		"beaten": return int(G.s.get("lost_day", -9)) >= int(G.s.day) - 1
		"thorn": return G.flag_get("thorn_seen")
		"cove": return G.flag_get("cove_seen")
		"boat": return G.flag_get("cove_boat")
		"lamp": return G.flag_get("lantern_lit")
		"shells": return G.flag_get("shell_full")
		"obs": return G.flag_get("obs_done")
		"vault": return G.flag_get("vault_done")
		"book": return G.flag_get("thorn_book")
		"wed": return G.married()
		"pet": return not G.pets().is_empty()
		"bigfarm": return G.s.plots.size() >= 80
		"deep10": return int(G.s.descent_best) >= 10
		"deep20": return int(G.s.descent_best) >= 20
		"ending", "after": return G.flag_get("ending")
		"who_me", "who_ashe", "who_dani", "who_all": return G.flag_get("ending") and String(G.s.get("finale_who", "")) == tag.substr(4)
		"ridge": return G.flag_get("ridge_seen")
		"hollow": return G.flag_get("hollow_seen")
		"hart": return G.flag_get("hart_seen")
		"hartdone": return G.flag_get("hart_done")
		"hall": return G.flag_get("hall_seen")
		"line": return G.flag_get("ridge_line")
		"beacon": return G.flag_get("work_beacon")
		"works": return G.works_done() >= 1
		"skerry": return G.flag_get("skerry_seen")
		"vow": return int(G.s.get("vows_best", 0)) >= 1
		"bell": return G.flag_get("bell_home")
		"fen": return G.flag_get("fen_house")
		"acre": return G.flag_get("land4")
		"wood": return G.flag_get("wood_shared")
		"tales": return G.flag_get("tales_done")
		"wnight": return G.flag_get("wn_done")
		"fest": return G.fest_key() != ""
		"night": return G.is_dark()
	if tag.begins_with("pk_"): return G.pk(tag.substr(3, tag.rfind("_") - 3)) == tag.substr(tag.rfind("_") + 1)      # something you chose: pk_<question>_<answer>
	return false

const LINES := {
	# Dani lives on the farm, not in NPCS: talk_dani_work says one of these before she gets down to business
	"dani": [
		["fen", "There's a new star over the mountain and it's yellow. ...That was YOU? I made a wish on that."],
		["acre", "You've got the Long Acre open? I used to look at that gate from the lane and think, whoever gets that open will never be home for tea."],
		["bell", "Two bells. I was hanging the washing out and I heard the one, and then the other, and I just stood there with a sock."],
		["hart", "You've been watching deer. You've got the face on. You used to look at me like that, over the hedge."],
		["hartdone", "Take me up there. Not to do anything. I want to lie in that long grass with you and have something walk past us as if we were a hedge."],
		["", "Your hat's on backwards. It's been on backwards since breakfast."],
		["", "I had a word with the scarecrow. He's agreed to stand up straight."],
		["", "There's tea in the pot. It's been in the pot a while. You can stand a spoon in it."],
		["", "I counted the turnips, and then I had to count them again, because the first number was silly."],
		["spring", "Smell that? That's a hundred things all deciding at once."],
		["summer", "I've put a jug of water under the hedge. That's yours. The other one's the hedge's."],
		["autumn", "Leaves in the gutter, leaves in the well, leaves in my boots. I'm not complaining. I'm listing."],
		["winter", "You go in and get warm. I'll be two minutes. ...I'll be ten minutes."],
		["rain", "It's watering itself today. Go and do something daft."],
		["evening", "I like it when the lamps come on in the village. It looks like somebody's threading beads."],
		["ending", "I slept with the window open. I haven't done that since we got here. I didn't know I wasn't doing it until I did."],
		["who_me", "I'm so proud of you I could be sick. Now pick up that bucket."],
		["who_ashe", "That was a kind thing you did for Ashe. You didn't make anything of it, either. I noticed. I notice most things."],
		["who_dani", "You could have asked anybody. You asked me. I've been going round all morning picking things up and putting them down again."],
		["who_all", "All of us at once. It shouldn't have worked. That's exactly why it worked."],
		["after", "They all walked right past here, going home. One of them shut the gate after her. I thought, well, she was brought up properly."],
		["ridge", "You smell of snow. In that coat. You'll tell me when you're going up there again and I'll find you a proper scarf."],
		["hollow", "There's pond in your ears. I don't want to know. I do want to know. Tell me at supper."],
		["hall", "You've got somebody walking about behind you. Not in a bad way. They wiped their feet."],
		["beacon", "You can see it from the back step. I took my tea out and just stood there till it went cold."],
		["works", "You've gone and got the whole valley mending things. You used to leave a tap dripping for a month."]],
	"marta": [
		["tales", "Wick's paid me. Four hundred and nineteen. I've had to start a new page, and I don't like it. I'd got used to him."],
		["pk_vault_home", "An envelope came for my aunt. She's been gone nine years. I've bought a kettle with it. She always wanted a better kettle."],
		["pk_bridge_stone", "I went up to look at your bridge. I took sandwiches. You don't go and look at a bridge, do you? I stayed an hour."],
		["pk_gate_open", "There was a goat in the shop. It had a look at the turnips, and left. I think it was checking my prices."],
		["fen", "I sold a man wicks, when I was a girl. He bought six, every month, and then he didn't. I kept his jar. It's still got six in it."],
		["acre", "Four more fields. I've ordered more seed. I've ordered a second shelf to put the seed on."],
		["bell", "That second bell. I had flour to my elbows and I stopped to listen, and the bread was better for it. Explain that."],
		["hart", "You've been up the drovers' road. There's burrs on you. I used to sell the drovers string. They bought a lot of string. I never asked."],
		["hartdone", "I put the outside leaves out the back now, of a night. In the morning they're gone and there's little pointy footprints. I've not told Brann. He'd put up a fence."],
		["", "Fenn tried to buy my old scales for the museum. I'm still using them, I said. He said that's what makes them interesting."],
		["", "There's a loose board by the flour. Step over it. I've been meaning to get it fixed for nine years."],
		["", "Tolly pays in fish. I've explained it to him. He explains it back."],
		["", "I can tell what sort of day you've had by which side of the counter you lean on."],
		["", "Bree came in for one bag of oats and left with two and a cat I didn't know I had."],
		["", "I don't sell anything I wouldn't put on my own table. Except the liquorice. That's for Pip."],
		["", "Have you had something hot today? That's not me being friendly, that's stock control."],
		["", "Someone keeps leaving exact change on the counter with nothing written on it. I've stopped worrying and started a jar."],
		["", "Somebody returned a kettle this morning because it whistled. I asked what they'd been hoping for."],
		["", "I keep a drawer for things people leave behind. Eleven left gloves. Not one right."],
		["", "If you're ever short, say so. I'd rather hear it from you than from your boots."],
		["", "Turnips again. Nobody ever writes a song about turnips, but here we all still are."],
		["", "Half of shopkeeping's knowing what people came in for. They're usually not sure."],
		["spring", "Everyone wants seed on the same morning, and everyone's surprised I've a queue."],
		["spring", "I've had the door open all day. You can smell the soil from the counter."],
		["summer", "I put the butter in the cellar and now the cellar's the best room in the house."],
		["summer", "Nobody cooks in this heat. I've sold nothing but cucumbers and string."],
		["autumn", "Jar season. If you've a pumpkin, I've a jar. If you've ten, I've a problem."],
		["autumn", "Best month for the till, worst for my back."],
		["winter", "I leave a lamp in the window till late. You'd be amazed who turns up."],
		["winter", "Quiet, this time of year. I do my sums twice, just for the company."],
		["rain", "Wet day. Your crops will be pleased, so try and look it."],
		["storm", "I've brought the sign in. Last storm it went as far as Odo."],
		["snow", "Wipe your feet. No, properly. There. Now you can stay."],
		["evening out", "I like the Square at this hour. Everybody's finished pretending to be busy."],
		["morning work", "Kettle's just off. Tell me what you need and then tell me how you are."],
		["h4", "You know I started with a barrow? One barrow, three turnips. I gave one of them away."],
		["h4", "Brann pays his bill early every month and thinks I haven't noticed he rounds it up."],
		["h6", "My mother said never get fond of a customer. Well. She never met you, did she."],
		["h8", "If I ever do shut up shop, I'd want it to go to somebody who'd give the third turnip away."],
		["home", "Sit anywhere but the chair with the ledger on it. That one's holding the house up."],
		["gather", "I brought a pie. If anybody asks, it's meant to be that flat."],
		["beaten", "I heard they carried you back. Sit down. No, before you talk. Sit."],
		["bigfarm", "I walked up past your place. All those rows! I told the next three customers I knew you."],
		["cove", "You've been down to the cove, there's sand on my floor. Best floor I've had in weeks, leave it."],
		["wed", "Married! I've had a cake tin put by since the first time you two stood at my counter not buying anything."],
		["deep20", "Twenty floors. I looked at that number a while. Come back for number twenty-one's sake, that's all I ask."],
		# v1.1
		["ending", "I've been up since four, and not one person's asked me for candles. Do you know how long it's been since nobody wanted candles?"],
		["who_me", "I saw your hand when you did it. Steady as a shelf. I'd have dropped it."],
		["who_ashe", "You gave it to him to do. I've sold that man lamp oil for thirty years and I never saw him look like that. I went and stood in the back for a bit."],
		["who_dani", "She lit it like she was lighting a stove. I thought, yes. That's how it should be done."],
		["who_all", "Everybody had a hand on it. I'd one hand on Wick and the other on the pie."],
		["after", "People stop in and don't buy anything now. They just stop in. I've put a second chair out."],
		["after evening", "The window lamp's still lit. I know we don't need it. I like it."],
		["ridge", "You've been up on the ridge? I went once, to prove something to somebody. I've forgotten what, and who."],
		["hollow", "Under the fen? With the door open? You'll want a towel. Take a towel."],
		["hall", "Four of them, stood in a row, in the dark, all that time? Did anybody think to take them a cake?"],
		["works", "I walked past it this morning and it was just there, finished, as if it always had been. That's how you know it's right."],
		["after winter", "First winter I can remember when nobody's looked at the hill before they've looked at the weather."],
		["fest", "Nobody's to buy anything sensible today. That's an order from a shopkeeper."],
		["storm h4", "Shop's shut to everyone but you. Sit there. Hold this. It's a cat."]],
	"brann": [
		["wood", "I kept a plank back. From the oak. I don't know what for yet. It'll say."],
		["tales", "I wrote to my brother. It took four goes. It says \"it got here\"."],
		["pk_bridge_stone", "I go over that bridge on my way to things that aren't that way."],
		["pk_bridge_iron", "That bridge hums when the wind's in the west. I tuned it. I didn't mean to, but I'm saying I did."],
		["pk_vault_next", "I made the poles for that stretcher. I made them a bit long. Some of you are tall."],
		["fen", "That tower in the fen's good work. Round, so the water's got nothing to lean on. I'd have liked to meet whoever did it. I'd have had notes."],
		["acre", "I heard you, breaking those boulders. Fourteen, was it? I was counting. You hit the ninth one wrong."],
		["bell", "Six bolts in that frame. I put in eight. It's been in the river once."],
		["hart", "The Hartwood. My grandad drove sheep through there. He said you'd get four hundred in at one end and four hundred and one out at the other."],
		["hartdone", "A temple with a wall missing. And it's MEANT? ...I've been a smith thirty years and I've never once left a side off and called it finished."],
		["", "Good hinge is one you never think about."],
		["", "Pip says I should put a sign up. There's an anvil. It's loud. That's the sign."],
		["", "Dropped a hammer on my foot in the spring. Hammer's fine."],
		["", "People bring me a broken thing and say sorry to it. I like that."],
		["", "Marta sends a pie every week. I send back the dish. Took me a month to work out she wanted it washed."],
		["", "Cold iron doesn't argue. Neither do I. We get a lot done."],
		["", "Your tools. You put them away dry. I notice."],
		["", "Wick asked me for something small and gentle. I made her a spoon."],
		["", "Mm. Sharp?  ...Give it here. There. Now it's sharp."],
		["", "A good hinge lasts longer than the man who hung it. I find that restful."],
		["", "People bring me broken things and say sorry. Don't say sorry. It's how I eat."],
		["", "Hot iron tells you when it's ready. People could learn from that."],
		["", "Somebody asked me for a decorative shovel. I've been thinking about it for two days."],
		["spring", "Plough season. Forty blades, and every one of them hit the same stone."],
		["summer", "It's hotter outside than in the forge. I went back in for the cool."],
		["autumn", "Everything wants mending before the frost. Good. I like a list."],
		["winter", "Best time for it. Warmest room in the village, and folk remember they like me."],
		["winter", "I leave the back door open for the cat. It isn't my cat. Nobody say anything."],
		["rain", "Rain on the forge roof. Best sound there is, after the other one."],
		["storm", "Keep away from the tall trees. And from Odo, he gets talkative."],
		["snow", "Shovel's by the door if you want to be useful. I'll not be offended if you don't."],
		["evening out", "I just stand here a bit after work. Lets my ears stop ringing."],
		["morning work", "Early. Good. Metal's honest in the morning."],
		["h4", "First thing I ever made was a horseshoe for a mouse. I was six. It was a very good mouse."],
		["h4", "Marta gives me too much change. I put it back in the jar when she turns round."],
		["h6", "I don't say much. I've noticed you don't mind. That's rarer than ore."],
		["h8", "I made a second one of something, in case you lost the first. That's all I'm saying about it."],
		["home", "It's just a house. Weapons are on the wall because the drawer's full of spoons."],
		["gather", "I'll sit at the edge, if it's all the same. I can hear fine from here."],
		["beaten", "What hit you? Show me where. Right. That's not you, that's the armour. Come by."],
		["vault", "Went and looked at the vault door. Whoever hung that knew what they were about. I took my hat off."],
		["deep10", "Ten floors on a blade I touched. I've told the anvil."],
		["bigfarm", "That's a lot of hoeing. Bring the hoe in. I can hear it from here."],
		["pet", "Your animal came in the forge, looked at everything, and left. Good manners."],
		# v1.1
		["ending", "Slept through. First time in years. Missed the milk."],
		["who_me", "Good clean strike, that. One go."],
		["who_ashe", "My father used to carry his bag for him. He'd have liked to see that."],
		["who_dani", "She's got a smith's wrist, your Dani. I told her. She said she knew."],
		["who_all", "I held it. You all held me. Heavy, that. Good heavy."],
		["after", "Had one of them stop by the forge that night, on his way up. Big fellow, crown. Looked at my hinges. Nodded."],
		["after", "Making a gate that opens both ways. Never saw the point before."],
		["ridge", "See the beacon? My dad did the ironwork. Basket on top's his. It's never held a fire in my time."],
		["line", "You mended the goods line with skysilver. Show me the splice. ...That'll hold. I'd have done it neater. It'll hold."],
		["beacon", "I can see it from the forge door. I've moved the anvil round so I can see it from the anvil."],
		["hollow", "There's a bell in the drowned place, is there? Is it cracked? Down the left side? ...No reason."],
		["hall", "That's good stone, up at the temple. Whoever laid that avenue never cut a corner. I checked. I went and looked at the corners."],
		["vow", "You went down there with one hand tied behind your back on purpose? Come here. Let me look at that armour."],
		["fest", "I made the skittles. They're iron. We've lost a few people's shins."]],
	"wick": [
		["tales", "I'm not in debt. It's horrible. I went in for eggs and I'd no idea what to do with my face."],
		["pk_vault_next", "They've got me a stretcher. A proper one. I lay down on it to test it, and slept till four."],
		["pk_vault_home", "My patient in the end bed had an envelope come, for her mother. She's had it under the pillow all week. She hasn't opened it. It's helping."],
		["fen", "I'm named after what's in a lamp, did you know? My mam thought it'd be lucky. I've never told anyone I was scared of the fen."],
		["acre", "My gran said the Long Acre was shut because it kept growing. The field, not the crops. I think she was joking. She didn't laugh, though."],
		["bell", "I tried to paint what it sounds like when the other one answers. It came out as a door. I'm keeping it."],
		["hart", "If you're going to the Hartwood, there's a flat stone the deer lick. I used to leave a carrot on it when I was little. I used to think it was the same deer."],
		["hartdone", "You drank out of the BASIN? The one the DEER... no, no, it's fine. You look very well. That's what's annoying."],
		["", "If you're going to fall off something, do it before noon. I've more bandages before noon."],
		["", "I labelled everything on that shelf last winter. Then I dropped the shelf."],
		["", "Brann made me a spoon. It weighs about as much as a door. I use it every day."],
		["", "Drink some water. I'm not asking."],
		["", "Most of healing is sitting next to someone and not looking worried."],
		["", "Tolly says he's never been ill in his life. He says it coughing."],
		["", "I've a tea for sleeping and a tea for waking up, and I've only mixed them up the once."],
		["", "You've a scratch on that hand. No, the other one. See, you didn't even know."],
		["", "You're holding your shoulder. You are. You're doing it now."],
		["", "I've run out of ginger, which means everyone's about to need ginger."],
		["", "Most of what I do is tell people to drink some water. They'd never do it for free, so I look serious."],
		["", "I drew the well today. It came out looking pleased with itself."],
		["", "If something hurts for more than a day, I'd like to know on the second day. Not the ninth."],
		["spring", "Everybody's sneezing and everybody thinks they're dying. They're near a tree."],
		["summer", "Hat. Water. Shade. I should have it painted on the door."],
		["autumn", "Mushroom season. Please show me first. Please. Even the ones you're sure of."],
		["winter", "Chilblains, coughs, and one man who licked a gatepost. I promised not to say who."],
		["winter", "Come in and stand by the fire. That's the whole treatment."],
		["rain", "Wet socks are how it starts. Whatever it is, that's how it starts."],
		["storm", "I sit up on nights like this. Somebody always comes."],
		["snow", "I've put ash on the path. If you're going to fall over, do it here."],
		["evening out", "I like to see everybody walking about. It's the opposite of my job."],
		["morning work", "You're upright and it isn't even noon. I'm calling that a good start."],
		["h4", "Grandfather used to hum when he worked. I caught myself doing it. I don't know the tune."],
		["h4", "There are forty jars on my shelf with names on. Yours is the one near the front."],
		["h6", "I used to draw what I was scared of. Lately it's mostly people having tea."],
		["h8", "I sleep now. Did I tell you that? The whole night. I thought you should know, since it's your fault."],
		["home", "Mind the drawings, some of them are still wet. Tea? It's the nice one, not the useful one."],
		["gather", "Nobody's hurt. I keep checking. It's lovely."],
		["beaten", "Let me see your eyes. Follow my finger. ...Good. Now follow my advice, for once."],
		["thorn", "You've been in Thornwood. There's a green in there I can't mix. I've tried for years."],
		["lamp", "I can see the harbour light from my window. I've stopped drawing the curtains."],
		["wed", "I cried at your wedding. Medically it was hay fever. Write that down."],
		["deep20", "I've made you something for the lower floors. It tastes terrible. That's how you know I worried."],
		# v1.1
		["ending", "Nobody's had the dream. I've asked everyone. I kept a list of who had it, and I've just been crossing people off."],
		["who_me", "You didn't look scared. I was watching. It's sort of my job. You looked like somebody putting a kettle on."],
		["who_ashe", "His pulse was a hundred and thirty. I had hold of his wrist. He told me to stop counting and look, so I did."],
		["who_dani", "She squeezed my shoulder going past. I think I was supposed to be the one doing that."],
		["who_all", "I had Marta on one side and the dog on the other, and I thought, if this goes wrong at least I'm between them."],
		["after", "I've run out of things to be worried about and it's making me quite nervous."],
		["after h4", "I'm drawing again. Not that. Just mushrooms. They're much better at holding still."],
		["ridge", "Snowbells! From the actual ridge? They only open when it's cold enough to hurt. I've always felt we'd get on."],
		["hollow", "There are lantern caps in the Hollow. They glow to be found. I've read about them. I've never been brave enough to go and be the one who finds them."],
		["hall", "I went as far as the gate. The big ones with the wings looked at me. I said good morning, and I came home."],
		["beacon", "I saw it from my window and thought it was a star, and then I thought, no, that's somebody."],
		["vow", "Please tell me that's not your blood. Please tell me it isn't anybody's."],
		["night", "You're up late. So am I. I won't tell if you don't."]],
	"tolly": [
		["tales", "Brann asked me for the goldfin one again. He ASKED. I pretended I had to think about it."],
		["pk_fish_millqueen_free", "I saw her this morning. She saw me. We left it at that."],
		["fen", "Odo went in the fen. ODO. He came back with mud to the knee and he was whistling."],
		["acre", "You DRAINED it? There was a pike in there. There was a pike in there with a NAME."],
		["bell", "I STOOD on that bell. Twice, I think. I said \"mind out\" to it."],
		["hart", "There's a mere up in the Hartwood. Don't look at me like that. I'm allowed to know about a pond."],
		["hartdone", "Turtles. You sit still, and they sit still, and at the end of it nobody's caught anything and everybody's had a nice time. It's the perfect sport."],
		["", "I'm not fishing, I'm sitting near a fish."],
		["", "There's a pike in there older than Pip. We nod."],
		["", "Fenn asked how old my hat is. I said it depends which bit."],
		["", "You want to know the secret? Get there first and shut up."],
		["", "Marta says I can't pay in fish. She takes them, mind."],
		["", "I had a good chair once. It's in the pond now. Long story, short pier."],
		["", "Worms are up. Something's turning over down there."],
		["", "Best thing I ever caught was a cold. Marta brought soup for a week."],
		["", "Fish don't care who you are. Saves a lot of time, that."],
		["", "Caught a boot this morning. Good boot. If you see a man hopping, send him over."],
		["", "Third plank on the pier's still a liar. We've an understanding now."],
		["", "I don't dive any more. I do stand in the shallows and think about it, loudly."],
		["", "You hold a rod like you're apologising to it. Do it like you mean it."],
		["spring", "They're waking up hungry. Everything's easy in spring. Don't get used to it."],
		["summer", "Too bright at noon. Come early or come late, or come for the company."],
		["autumn", "Salmon run. If you've anything else to do this week, don't."],
		["winter", "Ice on the mill pond. Cut a hole, sit still, regret nothing."],
		["rain", "Best fishing there is. They can't tell the rain from you."],
		["storm", "I'd not go out in that, and I once went down a flooded cellar for a playing card."],
		["snow", "Snow on the water. It goes in and it's just gone. I could watch that all day. I have, actually."],
		["evening out", "Evening bite's on. You can stay if you don't talk to it."],
		["morning", "You're up. Good. The fish have been at it for hours."],
		["h4", "My gran could tip a trout out of the river by hand. Said it tickled the both of them."],
		["h4", "Gran said Captain Veyra had a laugh you could hear underwater. I still listen for it, some days."],
		["h6", "There's two floats on my hook at home. One's the lad's. He'd have liked you. He liked a hat."],
		["h8", "I went out past my waist this week. First time since. I thought about who I'd tell, and here you are."],
		["home", "It's one room and it leaks, but it leaks towards the pond."],
		["gather", "Go on, sit down. I've warmed that bit of grass for you."],
		["beaten", "Been carried home a few times myself. It's not the falling, it's who's there after. Glad it was us."],
		["cove", "So you've found the cove. Pools at low water, mind. I had an argument with a boxfish in there once, and lost."],
		["boat", "You mended that old boat? T.B., it says on her. That's me. That's my boat. ...She looked good, going by."],
		["shells", "Heard you've filled the shell book. I had seven, for thirty years. Never could find a wentletrap."],
		["lamp", "Lamp's lit. I sat on the pier till it got light and never put a line in."],
		["deep10", "You went through the Cellars, then. Did it smell of salt? It should've. I'd worry if it didn't."],
		# v1.1
		["ending", "I went out on the pier, after. You could see the bottom. All the way out, you could see the bottom."],
		["who_me", "You did it same as you'd let a fish go. Both hands, then nothing. That's the way."],
		["who_ashe", "He's been holding his breath since I was a lad, that one. You could hear him let go of it."],
		["who_dani", "I said to Odo, that's how you light a thing. No fuss. Like you live there."],
		["who_all", "I'd a hand on Odo's sleeve. He'd a hand on mine. I'm not making anything of it. I'm only telling you."],
		["after", "Veyra's crew went by me that night, on the quay. One of 'em tipped his hat at the boat. She's a good boat."],
		["after evening", "I leave the lamp on the bow now. You never know who wants to come in."],
		["ridge", "There's char in that tarn. My mother used to say they were trout that had taken holy orders."],
		["hollow", "Fish that only bite in the dark. I respect that. I'm not at my best before dusk either."],
		["hall", "Lights in the wall at the end of your lane. I counted them from the boat. I count everything from the boat."],
		["skerry", "So now you've heard her ring. Nine years I told people I'd forgotten the sound of that bell."],
		["beacon", "You can get a line on it from the water. Beacon over the lighthouse, and you're dead on for home. Nobody's been able to do that since before me."],
		["snow", "I don't mind snow. It's only sea that's got lost."]],
	"ashe": [
		["tales", "Fifty years I've been turning that story over, looking for the end of it. And you had it in your pocket."],
		["wood", "There's a lot of sky where that oak was. I keep looking up to see what's wrong."],
		["pk_vault_shelf", "I went up to see Pip's shelf. I knew all eleven of them. I said good afternoon. You feel daft, and then you don't."],
		["fen", "I kept the lamps in here and he kept them in there. We used to nod, across the way. I ought to have gone and looked."],
		["acre", "That gate was shut the year I was born. The slate said twenty-five even then. I believe the number was a compromise."],
		["bell", "I go down of an evening and hold the rope. I don't ring it. I just hold it."],
		["hart", "The Hartwood. They told us at the school there was nothing up there worth calling. I've wondered since whether that was a warning or a kindness."],
		["hartdone", "They built it for something that would never say thank you, and left the side open so it needn't ask. That's better than anything we did with our four circles."],
		["", "I count the lamps from the top step. I've never needed to go down and check, but I do."],
		["", "People ask an elder for advice and then tell you what they've already decided. I find it saves time."],
		["", "I was young here. It's the same village. It's the knees that moved."],
		["", "Tolly was a dreadful little boy. He's grown into a dreadful old man, and I wouldn't change it."],
		["", "Fenn wants to write down everything I know. I told him to start with where I left my glasses."],
		["", "A quiet day is a thing somebody made. Remember that when you get one."],
		["", "I still set out a cup too many. You may as well have it."],
		["", "The stones over the river were old when my gran was cross about them."],
		["", "I'm older than the well, and I've been told off by both of us."],
		["", "They call me Elder. Nobody asked if I'd finished being the other thing."],
		["", "The lamps want trimming. The lamps always want trimming. It's a comfort, a job that never ends."],
		["", "I went upstairs for something. When I remember what, I'll tell you both."],
		["", "Sit a minute. You young people are always arriving. Try being here."],
		["spring", "I've seen eighty springs, and I still go out in the wrong coat."],
		["summer", "Too warm to be wise. Ask me in October."],
		["autumn", "The leaves come down and you can see the shape of things. I like it better than flowers."],
		["winter", "Long nights. Good. The lamps get to feel important."],
		["winter", "The first winter after the Calling, nobody lit a fire for a week. Then Marta's mother did. That was all it took."],
		["rain", "My knee said rain on Tuesday. My knee's never been thanked."],
		["storm", "Don't look at the lightning, look at what it shows you."],
		["snow", "It's very quiet, isn't it? I used to be frightened of that."],
		["evening", "This is the hour I like. The lamps and the sky about the same colour."],
		["morning", "Up before the lamps are out. Aldric was the same, before."],
		["h4", "I kept one card from the old deck. It isn't worth anything. It's the Two of Lamps. We just liked it."],
		["h4", "You remind me of someone, and I've finally worked out who. It's nobody. You're new. How nice."],
		["h6", "I've told you things I've told nobody, and the roof hasn't come in. I may tell you another."],
		["h8", "When I'm gone, somebody has to do the lamps. I'm not asking. I'm only looking at you."],
		["home", "Mind the step, mind the books, and mind me, I'm in a good mood."],
		["gather", "Hush, now. It isn't a good story unless somebody wants to interrupt it."],
		["beaten", "Down is easy. It's back up that counts, and here you are. Eat something."],
		["lamp", "You lit the harbour lamp. I haven't got a clever thing to say about it. Thank you."],
		["obs", "Fenn's got the old dome open? My husband proposed to me under that. He was looking the wrong way through it."],
		["vault", "The guild vault, standing again. I remember when it was only a cupboard with ambitions."],
		["thorn", "You've met the oak, then. I told it my troubles when I was nine. It's kept every one."],
		["wed", "I've married forty couples on that Square and I only cried at the one. I'll not say which. It was yours."],
		# v1.1
		["ending", "Well. I've got to find something else to feel guilty about. I've started with the state of my gutters."],
		["who_me", "I had a speech ready, you know, in case you asked me to do it. I'm so glad you didn't ask me to do it."],
		["who_ashe", "You put my hand on it. I've been trying to think what to say to you about that for days. I haven't got there. Have a biscuit."],
		["who_dani", "I'd have chosen her as well. I'd never have thought of it, but I'd have chosen her."],
		["who_all", "All of us. I kept thinking somebody would be left out, and I kept counting, and nobody was."],
		["after", "The circles don't hum any more. I miss it. You can miss a thing you were glad to see the back of."],
		["after h6", "I've been telling the children what happened. I used to leave out the part where I rang it. I don't now. They're very decent about it."],
		["ridge", "I carried coal up to that beacon when I was nine. Two buckets. I'd like to say I did it for the village, but there was a girl."],
		["hollow", "So it's open. That's where they taught us to call. Nobody ever taught us to stop. I've thought about that."],
		["hall", "My mother walked with the Warden. Said it was like being followed about by a hedge that liked you."],
		["beacon", "I'd forgotten what it does to the clouds. Come and stand here. There. Pink underneath, like the inside of a shell."],
		["vow", "The vow stone. We used to dare each other. I once swore to go a week without talking. It was the longest afternoon of my life."],
		["works", "There used to be a word for this, everybody turning out to mend a thing that wasn't theirs. I think the word was just 'Tuesday'."]],
	"fenn": [
		["tales", "I've had nine buttons handed in since. NINE. People come in and they say, I don't know if this is anything."],
		["pk_obs_you", "I've worn out the little wheel. Brann's making me another little wheel."],
		["fen", "Seven lamps and a tower! It's on the oldest map I've got. It says HERE YOU CAN STOP WORRYING. I thought that was a place name."],
		["acre", "I've had the glass on your new fields. From up here you can see the furrows from the last time, under yours. They line up."],
		["bell", "He told me the year! He came in and stood by the geodes with his hat on and told me. I've written it down. I put \"cold hands\". It seemed like the important part."],
		["hart", "The temple in the Hartwood! Fifth century, or a very good joke from the sixth. Did you see the plan on the wall? With the HOOVES?"],
		["hartdone", "I've withdrawn my paper. 'On the Collapsed West Wall.' It didn't collapse. There wasn't one. Eleven pages. I've never been so happy."],
		["", "I've put a label on the door that says 'door'. It's for completeness."],
		["", "Do you know, there are four kinds of old nail? You don't look as pleased as I'd hoped."],
		["", "I dropped a thing today that had survived nine hundred years. It survived."],
		["", "Marta sold me a colander. I'm keeping an open mind."],
		["", "The past is mostly crockery. People don't like to hear it."],
		["", "If you find anything with writing on it, please don't clean it. If you find anything with teeth, please don't bring it."],
		["", "I've started talking to the exhibits. It's only a problem if one of them corrects me."],
		["", "I do like a visitor. You're allowed to touch the bench."],
		["", "Do you know, someone asked if the pedestals were for sale. The pedestals."],
		["", "I've relabelled the third case. It said 'spoon'. It now says 'spoon?'. I feel much better."],
		["", "Everything old was new once and somebody was cross about it."],
		["", "I counted the visitors this week. There were four, and one was a pigeon. I let it finish."],
		["", "If you ever find half of something, bring me the half. I've got a lot of other halves."],
		["spring", "Things come up in spring. Ploughs find them. I stand at the edges of fields, hopefully."],
		["summer", "The light gets as far as the back wall in summer. I move the sketches. It's my only exercise."],
		["autumn", "Autumn's the best season for a museum. Everyone's in the mood for something finished."],
		["winter", "On a cold night you can see twice the stars. I've checked. I counted, then I counted again."],
		["rain", "I like a wet day. People come in to be dry and leave knowing about pottery."],
		["storm", "I've put sacks along the sill. The coin and I are both on the high shelf."],
		["snow", "There were fox prints right up to the museum door this morning. It'd read the opening hours and gone."],
		["evening out", "I do come out, you know. I'm told it's good for me. I'm keeping notes."],
		["morning work", "Oh, good, you're early. I haven't become boring yet."],
		["h2", "I write my sevens with a bar through them. You'd be surprised how many friends I've lost over it."],
		["h4", "I used to look at one star for a whole winter. It turned out to be a lamp in somebody's window. Still counts."],
		["h6", "I never post the letters I write. I think you might be the first person who'd have got one."],
		["h8", "I've started a new case. It's got your hat in it. A drawing of your hat. I'm not mad."],
		["home", "Those are the letters. Those are the other letters. Do sit on the ones that say 'draft'."],
		["gather", "Everyone's here, and nobody's behind glass. It's rather good, isn't it?"],
		["beaten", "They said you were hurt. I came as far as the door, twice. I'm glad you're up."],
		["obs", "I was at the great telescope till four. I've a crick in my neck, and I'd not swap it for a crown."],
		["cove", "There are carvings in the sea cave? How many boats? No, don't tell me. ...How many boats?"],
		["shells", "Eight of eight shells. I've never finished a set in my life. May I just stand near it?"],
		["vault", "Pip let me catalogue the vault. He timed me. I asked for longer."],
		# v1.1
		["ending", "I had a case built for it. The card. Glass, brass corners, a little light. It's the best thing I've got, and it's empty, and I'm never putting anything in it."],
		["who_me", "I noted down the time and I noted down the weather and then I found I'd put my pencil down."],
		["who_ashe", "I've interviewed him nine times about that night. He never once mentioned his hands. I'd have written down his hands."],
		["who_dani", "For the record she said 'right'. That was all. I've underlined it."],
		["who_all", "I've a list of everybody who was touching the card. It's the first list I've ever made where I'm on it."],
		["after", "People have started bringing me things and telling me who they belonged to. It's ruined the catalogue. It's wonderful."],
		["ridge", "You've been in the bothy! Did you read the log? Don't read the log. There's an entry about the tarn that lacks context."],
		["line", "You mended the line! I've been up twice already. I was sick once. It's a marvellous view, both ways."],
		["hollow", "A choir! It's a choir, not a crypt, I've been saying so for years, to a man in a different valley who won't answer my letters."],
		["hall", "You choose one and it comes DOWN? Off the PLINTH? Do you know how many museums that would ruin?"],
		["beacon", "I had to recalibrate the telescope. There's a new star, and it's forty yards up a hill, and Brann's father made it."],
		["skerry", "A bell off the Marrow Lass? Is it dated? No. You're right. Leave it where it is. ...Is it dated, though?"],
		["rain", "I like the rain. It's the sound of absolutely nobody visiting a museum. Come in, come in."]],
	"bree": [
		["wnight", "My hands are better! I've got a callus shaped like a bell rope. I'm showing everybody."],
		["wood", "The beetle's fine, by the way. The one from the oak. He's got a whole branch."],
		["pk_gate_latch", "She's got her chin on the gate. She's not trying it. She's only making sure it's still shut."],
		["pk_gate_open", "She was out all night again. She's got a look on her. I put the kettle on, as if she were one of mine."],
		["fen", "There's a hare on the far island. How did he get there? Did he use the boards? Did he LOOK BOTH WAYS?"],
		["acre", "There's a hole in your thorn field with a ladder in it and I have NOT been down it. I looked. Looking isn't down."],
		["bell", "When the bells go the cows all look the same way. It's not towards the bells. I'm looking into it."],
		["hart", "DID YOU SEE THEM. Don't tell me how many. Tell me how many. Did they do the ears?"],
		["hartdone", "I go up on my day off now and I just lie in the long grass. A hare sat on my boot. I've not washed the boot."],
		["", "The pony's worked out the latch. I've put a better latch on. She's looking at it."],
		["", "You can always tell a good dog. They look at you like you're the good dog."],
		["", "I had eleven animals this morning and I've twelve now, and nobody will say who came in."],
		["", "The goat ate my list. It said 'feed goat', so fair enough."],
		["", "Talk to them. Doesn't matter what about. I do them the weather."],
		["", "I've straw in my boots, my hair and, somehow, my tea."],
		["", "Sit still for long enough and something will come and sit on you. That's all I know about animals."],
		["", "Fenn's scared of the geese. Everyone's scared of the geese. I'm scared of the geese."],
		["", "The goat's learned the gate. I've learned the goat. We're about even."],
		["", "People say 'dumb animals'. I've met people."],
		["", "If one of yours goes quiet, sit with it. Don't do anything. Just be a wall that breathes."],
		["", "I've hay in places hay can't get to."],
		["", "Somebody brought me a duck to train. To do what? He hadn't thought that far."],
		["spring", "Lambs. I've had two hours' sleep and I'd not swap it. Ask me again at four."],
		["summer", "Fill the troughs twice a day in this. They'll not tell you, they'll just look at you."],
		["autumn", "They're all getting their thick coats. I'm jealous, mine's got a hole in."],
		["winter", "Everyone's in, everyone's warm, everyone's farting. That's winter in a stable."],
		["rain", "The ducks are having the best day of their lives. Everything else blames me."],
		["storm", "I sleep in the straw on nights like this. They settle if they can hear you snore."],
		["snow", "The dog's been out in it since dawn. I think she thinks she made it."],
		["evening out", "I washed. This is me washed. Say something nice."],
		["morning", "I've been up since half four. Afternoon."],
		["h2", "They like you. They don't like everybody. They don't like the postman, and he's lovely."],
		["h4", "I came here with one horse and a black eye, and I'm not telling you which gave me the most trouble."],
		["h6", "I talk to them more than I talk to people. You're getting to be the exception. Sorry about that."],
		["h8", "I put your farm's name on my wall, with the paw prints. It's the only one on there without a paw."],
		["home", "Shove the dog off. You won't manage it, but she likes to be asked."],
		["gather", "Something's trodden in the cake. It wasn't mine. It was mine."],
		["beaten", "You look like something I'd put on straw and check every hour."],
		["pet", "How's that companion of yours? No, sit. Tell me all of it. What does it do with its ears?"],
		["bigfarm", "All that land, and you still do the rounds yourself. They notice, you know."],
		["cove", "Take them down to the cove at low water. Dogs lose their minds. It's wonderful."],
		["wed", "Best wedding I've been to. The goat only ate the one bouquet."],
		# v1.1
		["ending", "Every animal I've got slept through, and then they all got up at once and looked east. Even the ducks. You've never seen a duck look thoughtful."],
		["who_me", "You were ever so calm. I was holding on to the goat. The goat was calm as well."],
		["who_ashe", "I cried. I'm not embarrassed. I cry at foals."],
		["who_dani", "Dani told me she nearly dropped it. She told me not to tell you. I've told you."],
		["who_all", "The dog had her nose on it too. Nobody mentions the dog. I'm mentioning the dog."],
		["after", "That woman with the seed in her fist, she stopped by the paddock. She'd a really good look at the turnips and she said 'plant them closer'. So I have."],
		["ridge", "Goats! There are wild goats! What are they like? Are they rude? I bet they're so rude."],
		["hollow", "Are there newts? You went to an ancient drowned temple and you didn't check for newts?"],
		["hall", "Is one of them really a fox? Does it want anything? Would it like to be brushed?"],
		["line", "I put a hen in the basket. Only halfway! She loved it. She's insufferable now."],
		["works", "Everyone's been so nice about it I've started mending things that aren't broken."],
		["after spring", "Eleven lambs. No bad ones. My dad used to say you'd get a spring like that once, and you'd know."],
		["fest", "I've entered the goat in everything. She doesn't know. It'd go to her head."]],
	"odo": [
		["tales", "Somebody left a sandwich on the ferry, Thursday. Cheese and pickle. Nobody'll say who."],
		["pk_fish_lionmane_free", "He comes up under the lights, about nine. I don't tell anybody. I've told you. That's different."],
		["fen", "\"Fen Light, showing.\" I've inked it in. I went over it twice."],
		["acre", "\"Long Acre, under plough.\" Haven't had to write that before. Had to look up how to spell plough."],
		["bell", "One bell's a time. Two bells is a bearing. I've marked it on the chart, for anybody coming home in fog."],
		["hart", "They took the road off my chart. The one through the Hartwood. No boats on it, they said. I drew it back in."],
		["hartdone", "I followed a white hart once. In a boat. It was a wave. But I was very moved, at the time."],
		["", "I write down every boat. Some days I write down 'no boats'. It's still a full page."],
		["", "There's a gull I call Regret. Always about, and wants my lunch."],
		["", "A knot's just a promise you make to a rope."],
		["", "People say the sea's empty. They've not tried to park in it."],
		["", "I painted the pier rail. If you've a green hand tomorrow, that's why."],
		["", "Tolly won't come out in the boat. I've stopped asking. I've not stopped keeping his seat."],
		["", "Tide table's on the wall. It's always right. It's the only one of us that is."],
		["", "Harbour's a funny word. It's just a wall that's on your side."],
		["", "Gull took my sandwich. Looked me in the eye while it did it. We both knew."],
		["", "Harbour's quiet. That's either good or it's about to be very interesting."],
		["", "A knot you can't undo isn't a knot. It's a decision."],
		["", "I've been to sea, and I've been sat looking at it. The second one's drier."],
		["", "Tide goes out, tide comes in. I don't know why everyone else needs a calendar."],
		["spring", "Sardines are in. So are the gulls. So that's the gulls' sardines in."],
		["summer", "Calm water, good light. Days like this are how they get you."],
		["autumn", "Wind's going round to the west. Tie down anything you're fond of."],
		["winter", "Sea's warmer than the air. She steams, first thing. Come and see it once."],
		["rain", "Rain on the sea. Waste of good water, if you ask me."],
		["storm", "Everyone's in. I've counted. I've counted three times. Everyone's in."],
		["snow", "Never settles on the pier. Salt. There's a lesson in that, but I'm cold."],
		["evening out", "I come up for the company. Don't tell the gulls, they'll follow."],
		["morning", "Tide board's right for once. I moved the tide."],
		["h2", "You ask a lot of questions about the lamp. ...Go on, then. Not today. But go on."],
		["h4", "There was a boat called the Marrow Lass. That's all of that story you're getting while it's light."],
		["h6", "I was a lad when the lamp went out. It was my night to mind it. There. Now you know why I count."],
		["h8", "You never once asked whose fault it was. I noticed. I notice everything, it's all I do."],
		["home", "That chart's got no land on because I know where the land is. It's under my feet."],
		["gather", "I'll stop till the tide turns. ...I'll stop till the one after."],
		["beaten", "Came in on your back, I hear. Every boat I like has done that once."],
		["lamp", "I go up at dusk and check it. It's always lit. I go up anyway."],
		["cove", "You've been to the cove. Did you look at the cave wall? Aye. Well. Somebody had to write it down."],
		["boat", "That's Tolly's old boat you've floated. He'll go quiet about it. Let him."],
		["deep10", "Ten floors down's further than I've ever been from the sky. Bring some of it back with you."],
		# v1.1
		["ending", "Lit the lantern that night, same as always. Stood there. Realised I wasn't doing it so they'd see. I just like it lit."],
		["who_me", "I'd have taken it off you if your hand shook. It didn't shake."],
		["who_ashe", "He looked at me, after. We're the two that let a light go out, him and me. He didn't say it. He gave me his chair."],
		["who_dani", "She's steady. You want somebody steady on a rope. You've got one."],
		["who_all", "Never been part of a crew that size. Went all right."],
		["after", "No boats lost. I say it every night, still. I used to say it like a man touching wood."],
		["ridge", "High Beacon, aye. When that was lit you could bring a ship in with your eyes shut. When it wasn't, we only had me."],
		["beacon", "Two lights. I've waited all my life to be able to say 'keep the lighthouse under the beacon'. I said it to a gull this morning."],
		["skerry", "He took you out to the Skerry. He's never taken me. No, that's right. That's as it should be. ...What did he say?"],
		["hollow", "All water's joined up, you know. You pour it out in the hills and I'm mopping it up in a week."],
		["hall", "I'd have the Knight. You don't have to talk to a knight. You just both stand there."],
		["works", "I don't hold with fuss. But I went and had a look at it, and then I went back and had another one."],
		["storm", "Everything's tied down. I went round twice. Then I went round once more for you."]],
	"wren": [
		["tales", "I told the bees yours. They liked the part with the bucket, or they liked the sun coming out. It's hard to say."],
		["pk_fish_dawnkoi_free", "I still get up for her. First light. It's nicer now. I'm not checking any more. I'm only visiting."],
		["fen", "Bogbean honey. It's nearly black, and it tastes the way that place smells, and I can't stop eating it."],
		["acre", "All that new ground, and it hums. Put your ear on it. It isn't bees. I'd know."],
		["bell", "The bees go quiet for the second bell. Not the first. They've heard the first."],
		["hart", "You'll find clover in the Hartwood. My bees go. It's four miles. They come back smelling of deer and very pleased with themselves."],
		["hartdone", "Did you leave something on the stone? You don't have to. But it's a bit like saying hello."],
		["", "They've been in the lavender again. You can taste it if you know, and now you know."],
		["", "I was only stung the once this week, and I'd have stung me too."],
		["", "If one lands on you, you've been chosen. Hold still and be flattered."],
		["", "Tolly put honey on a fish hook. I've not decided if I'm speaking to him."],
		["", "A hive never argues about whose turn it is. I tried to tell Pip that. He wrote it down and pinned it up."],
		["", "I hum when I'm working. They started it."],
		["", "Somebody's planted foxgloves along the lane. It was me, but I like to say somebody."],
		["", "You smell of outside. That's a compliment."],
		["", "I told the bees about you. You have to tell them things. They were polite about it."],
		["", "Eleven colonies. If one of them ever learns to read, I'm finished."],
		["", "There's a smell just before a swarm, like bananas and bad news."],
		["", "I got stung on the thumb. I'd have done the same, it was a stupid thumb."],
		["", "Everybody wants honey, and nobody wants to hear about drones. I'm only saying it's interesting."],
		["spring", "First clover. They came home yellow to the knees. Bees have knees, before you ask."],
		["summer", "They're bearding on the hives in this heat. It means they've all gone out on the step."],
		["autumn", "They throw the drones out in autumn. I look away. It's a family matter."],
		["winter", "I put my ear to the hive and they hum. All winter. It's the best thing I know."],
		["rain", "Bees don't fly in rain. Thirty thousand of them in there, all being bored at each other."],
		["storm", "I've put bricks on the lids. If you see a hive going past, wave."],
		["snow", "Leave the snow on the hive. It's a blanket. Everyone wants to be helpful and brush it off."],
		["evening out", "I've left the veil at home. This is what my face does, sorry."],
		["morning", "Shh. They're just getting going."],
		["h2", "You didn't flap. The first time you came near the hives. That's when I decided about you."],
		["h4", "I press a flower every day and write the weather down. I couldn't tell you why. In case someone asks."],
		["h6", "I'm better with things that hum. You hum, a bit. When you're digging. You do."],
		["h8", "If I move a hive an inch they can't find it. If I moved you an inch, I think I'd have the same trouble."],
		["home", "Mind the press, there's a cowslip in it, and it's had a long day."],
		["gather", "It's a bit like a hive, isn't it? Everybody humming, and somebody's brought cake."],
		["beaten", "Honey on it. On everything. And have the rest on toast."],
		["thorn", "You've been into my wood! Did it say anything? It does, if you're slow."],
		["book", "My pages. All four. I'd made up my mind the oak had read them. I'm so glad it was you instead."],
		["cove", "Sea holly at the cove, up by the cliff. It makes a honey that tastes like being away."],
		["bigfarm", "My girls have been at your fields. I can taste your farm in this week's frame. It's good."],
		# v1.1
		["ending", "They've swarmed. In the dark. They went up over the roof in one long ribbon, and then they came home. I've never seen it before and I don't think I'll see it again."],
		["who_me", "You smelled of woodsmoke and thunder for two days. They kept landing on your coat."],
		["who_ashe", "I left a jar on his step, after. He left the jar back, washed, with a pebble in it. That's the longest talk we've ever had."],
		["who_dani", "She came to see the hives the next morning. She didn't say much either. It was lovely."],
		["who_all", "I don't like crowds. I didn't notice it was one."],
		["after", "The honey's different this year. It doesn't taste of anything new. It's just stopped tasting of something."],
		["ridge", "There's heather on the ridge, under the snow. If the wind's right they'll go all that way for it, and come home drunk."],
		["hollow", "Moon lilies. They open at night, and the moths do the work. It's the same as mine, only everybody's whispering."],
		["hall", "The Warden's all thorn and moss. I'd like to know what pollinates it. I'd like to know very much."],
		["beacon", "Moths, now, up there. Hundreds. I went and asked them to be sensible."],
		["works", "I brought the flowers. Nobody asked me. Nobody said anything. They just moved up so there'd be room."],
		["night", "Shh. They're asleep. You can hear it if you put your ear just there."],
		["after autumn", "I've stopped telling them the bad news first. There hasn't been any."]],
	"pip": [
		["wnight", "I've changed the book. There's a column now that says \"seen with own eyes\". It's mostly for you."],
		["pk_vault_home", "One of them came in and signed on. Somebody's granddaughter. She said, what's the pay like? I said, reliable."],
		["pk_vault_shelf", "It's Friday. I've unlocked it. I know. I know nobody's coming. I've put a chair out."],
		["pk_vault_next", "You've not needed the stretcher. Good. I'd like it to go its whole life without being needed."],
		["fen", "Took the short way back from the Descent, past the fen. You can see your feet now. I'd got used to guessing."],
		["acre", "More farm! And you still come down the Descent. If I had that much farm I'd never go anywhere."],
		["bell", "I pulled on that rope and all. My form says \"recovered: one bell\". Under \"reward\" I've put \"see Ashe's face\"."],
		["hart", "There's a road up past the pass, going west. The Hartwood. I've never had a contract for it. Nobody's ever wanted anything up there hit."],
		["hartdone", "A herd's just a guild with better hearing. One of them's always on watch, and nobody argues about whose turn it is."],
		["", "The board's got forty pins in it and I know where I was for every one."],
		["", "Rule one's come back. There isn't a rule two. People keep asking."],
		["", "The dog has the good chair. I'm only guildmaster."],
		["", "I used to go down there myself. Now I stand at the top and count. It's harder."],
		["", "Somebody handed in a contract with a bite out of it. I've filed it under 'done'."],
		["", "You don't have to be brave. You just have to have packed properly."],
		["", "Wren gave me a talk about bees and teamwork. I've put it on the wall. It's gone over very badly."],
		["", "I've lent out six lanterns and got seven back. I'm not asking."],
		["", "Board's full, purse is full, dog's full. It's been a good week for the guild."],
		["", "Rule one of the guild: come back. Rule two's about the biscuits."],
		["", "A lad asked me what the pay was like. I said, compared to what. He's thinking about it."],
		["", "Contract says 'slay ten'. It doesn't say 'frame ten and hang them in the hall'. I've had to add a line."],
		["", "I keep the maps because they're wrong in different places. Lay them all together and it's nearly true."],
		["spring", "New recruits, every spring. Lovely clean boots. I give it a week."],
		["summer", "It's cool on the pass, I'll give it that. The dog's moved into the cellar."],
		["autumn", "Everyone wants one more big contract before the snow. That's when I start saying no."],
		["winter", "Pass is shut to anybody with sense. So we're as busy as ever."],
		["rain", "Wet rope, wet stone, wet dog. Two of those'll kill you, and the third's sat on my bed."],
		["storm", "Nobody goes out in this on my book. I've hidden the book."],
		["snow", "I send the dog ahead. She's never fallen in anything. I've fallen in most of it."],
		["evening out", "Long walk down, but the company's better, and nobody down here's bleeding."],
		["morning", "I'm a morning person. It's the rest of the day I've had complaints about."],
		["h2", "You read the small print on the contract. I nearly wept."],
		["h4", "I used to go down, you know. I was good, too. Then one day I counted the ones who weren't back."],
		["h6", "I darned that vest twelve times. You can tell a lot about a year from where the holes are."],
		["h8", "I've put you down in the book as 'comes back'. It's the highest rank there is. I made it up. It's still true."],
		["home", "That's every map of the place there is. The big one's by a man who never went. It's the best of the lot."],
		["gather", "Deal me in. The dog's watching my cards. She's got a terrible face for it."],
		["beaten", "You came back. That's the job. The rest of it's only money."],
		["deep10", "Ten floors. I've had to rule a new column."],
		["deep20", "Twenty! I went and told the dog, and she stood up. She doesn't stand up for anybody."],
		["vault", "I sleep in the vault some nights. Don't look like that. It's the first time anything of ours has had a proper door."],
		["wed", "The guild's gift is under the bed. It's a rope. It's a very good rope."],
		# v1.1
		["ending", "I've closed the ledger. The missing one. I ruled a line under it, and then I went and got a new pen, because it deserved a better line than that."],
		["who_me", "I had money on you doing it yourself. I had money on all four, mind. It's how I stay calm."],
		["who_ashe", "The old man, eh? I took my hat off. I've had that hat on since the spring before last."],
		["who_dani", "I've told her there's a place at the guild if she wants it. She asked what it paid. I've withdrawn the offer. We can't afford her."],
		["who_all", "Nobody went in alone and nobody came out alone. That's the whole of the guild handbook. That's all it says."],
		["after", "Contracts are different now. Last week someone asked us to go down and see if it was nice."],
		["ridge", "Skysilver. We'd a lad came back with a lump of that once. Wouldn't sell it, wouldn't say where. Just kept taking it out and looking at it."],
		["hollow", "The vow stone's real? I've got a whole shelf of guild rules that start 'no member shall touch the vow stone', and I thought it was a joke."],
		["hall", "They let you take a totem out? Is there a form? There should be a form. I'll draw up a form."],
		["vow", "You went down under a vow and you came back. I've added a column. It's a very small column. It's just you."],
		["line", "Can the dog go in the basket? She's asking. I'm not asking. She's asking."],
		["works", "I'd have sent the guild round to help, but I counted, and they were all there already."],
		["fest", "I'm judging. I can be bribed. I'm telling everyone, so it's fair."]]}

# ---- greetings called across the street, over and above GREET: [weather or time tag, text]
const HAILS := {
	"marta": [["rain", "You'll catch your death!"], ["snow", "Mind the step, it's ice!"], ["evening", "Home soon? You should be."]],
	"brann": [["rain", "Wet."], ["snow", "Cold."], ["evening", "Long day. Good one."]],
	"wick": [["rain", "Hood. Up."], ["snow", "Gloves?"], ["evening", "Get some sleep tonight."]],
	"tolly": [["rain", "Lovely, isn't it?"], ["snow", "Fish are warmer than we are."], ["evening", "They're biting, if you're quick."]],
	"ashe": [["rain", "My knee was right."], ["snow", "Listen to that. Nothing."], ["evening", "Lamps are lit. Off you go home."]],
	"fenn": [["rain", "Come in and see a pot!"], ["snow", "I found a very good icicle."], ["evening", "Clear sky later. I'm only saying."]],
	"bree": [["rain", "Ducks say hello!"], ["snow", "Seen the dog? White one. Well. Today."], ["evening", "I'm nearly clean!"]],
	"odo": [["rain", "Boats are in."], ["snow", "Never settles on the pier."], ["evening", "Tide's going. So am I, in a bit."]],
	"wren": [["rain", "They're all indoors. Bored."], ["snow", "Leave the snow on the hives!"], ["evening", "Goodnight, if I don't see you."]],
	"pip": [["rain", "No contracts today. Go home."], ["snow", "Dog went that way. Follow the holes."], ["evening", "All back safe. Counted."]]}

# ---- overheard: [who, who], then turns. 0 is the first speaker, 1 the second
const CHATS := [
	[["marta", "brann"], [0, "You overpaid me again."], [1, "Didn't."], [0, "By four gold."], [1, "...Tip."]],
	[["marta", "wick"], [0, "Are you eating?"], [1, "I'm the healer, Marta."], [0, "That isn't what I asked."]],
	[["marta", "ashe"], [0, "Your lamp oil's in."], [1, "I ordered that in spring."], [0, "And here it is, in time for the dark."]],
	[["marta", "bree"], [0, "Your goat was in my shop."], [1, "Did she buy anything?"], [0, "She had a cabbage."], [1, "Put it on my bill."]],
	[["marta", "fenn"], [0, "It's a colander, Fenn."], [1, "It might be ceremonial."], [0, "I sold it to you. As a colander."]],
	[["brann", "pip"], [0, "Bent it again?"], [1, "It hit a wall."], [0, "Walls don't hit."]],
	[["brann", "ashe"], [1, "The gate still squeaks."], [0, "I like it. I know when you're about."]],
	[["brann", "wren"], [1, "They like the forge smoke. Calms them."], [0, "Calms me."]],
	[["brann", "tolly"], [0, "Hooks are ready."], [1, "How many?"], [0, "How many do you lose?"], [1, "...Better do double."]],
	[["wick", "pip"], [0, "How many this week?"], [1, "Three. All walking."], [0, "I'll take that. I'll take three walking."]],
	[["wick", "tolly"], [0, "How's the chest?"], [1, "Still on the front of me."], [0, "Tolly."], [1, "It's better, lad. Honest."]],
	[["wick", "ashe"], [0, "I found another of my old drawings."], [1, "Bring it round. I'll tell you what you were looking at."]],
	[["wick", "bree"], [0, "Is that a bite?"], [1, "It's a kiss with teeth in."], [0, "Sit. Down."]],
	[["tolly", "odo"], [0, "Big one off the point last night."], [1, "How big?"], [0, "Depends who's asking."], [1, "The harbour master."], [0, "Very small, then."]],
	[["tolly", "odo"], [1, "You could come out in the boat."], [0, "Aye. I could."], [1, "I'm not saying today."], [0, "I know you're not."]],
	[["tolly", "ashe"], [1, "You smell of pond."], [0, "Pond smells of me."]],
	[["tolly", "wren"], [0, "Does honey work on a hook?"], [1, "Don't you dare."], [0, "...It works a bit."]],
	[["ashe", "fenn"], [1, "How old would you say this is?"], [0, "I was there when it was bought."], [1, "Would you mind being labelled?"]],
	[["ashe", "odo"], [0, "It's lit, Odo."], [1, "I know."], [0, "You can stop looking."], [1, "I know."]],
	[["fenn", "pip"], [0, "Might I see the vault inventory?"], [1, "Which one?"], [0, "There's more than one?"], [1, "Oh, you're going to have a lovely time."]],
	[["fenn", "wren"], [0, "What's that one called?"], [1, "Speedwell."], [0, "What was it called before?"], [1, "Before what?"]],
	[["fenn", "bree"], [1, "The parrot's learned your cough."], [0, "I don't cough."], [1, "It does a very good one."]],
	[["bree", "wren"], [0, "Swap you. One goat, one hive."], [1, "Which goat?"], [0, "...Never mind."]],
	[["bree", "pip"], [0, "Your dog's fat."], [1, "She's retired."], [0, "She's four."]],
	[["odo", "wren"], [0, "One of yours came right out to the pier."], [1, "She'd have been lost."], [0, "Sat on my hand a while. I walked her back."]],
	[["odo", "marta"], [1, "Two loaves. You live alone."], [0, "Gulls."], [1, "You tell everyone not to feed them!"], [0, "I tell everyone else."]],
	# v1.1 (see CHAT_NEED)
	[["tolly", "odo"], [0, "Fancy a run out to the Skerry?"], [1, "You've never asked me that."], [0, "I'm asking."], [1, "...I'll get my hat."]],
	[["ashe", "marta"], [1, "You've not been in for lamp oil."], [0, "I've not been sitting up."], [1, "Good."], [0, "I might get some anyway."]],
	[["brann", "ashe"], [1, "Your father'd be proud of that basket."], [0, "It's his basket."], [1, "I know whose basket it is."]],
	[["fenn", "wick"], [0, "Would you like to come up in the goods line?"], [1, "Is it safe?"], [0, "It's very educational."], [1, "That isn't what I asked."]],
	[["bree", "odo"], [0, "Can hens get seasick?"], [1, "Why?"], [0, "No reason."]],
	[["pip", "ashe"], [0, "What do I do with an empty column?"], [1, "Leave it empty."], [0, "It looks odd."], [1, "It looks marvellous."]],
	[["wren", "wick"], [1, "Do the moon lilies really only open at night?"], [0, "They open when nobody's looking."], [1, "I know the feeling."]],
	[["marta", "pip"], [0, "You carried one plank."], [1, "I supervised."], [0, "You ate four sandwiches."], [1, "It was a long plank."]],
	# v4.7: in the Last Lamp of an evening (CHAT_NEED "inn"), and when somebody's called on somebody (CALLS)
	[["brann", "odo"], [0, "Mended your rope."], [1, "I never asked you to."], [0, "Boat did."]],
	[["tolly", "pip"], [1, "How big was it this time?"], [0, "I haven't said a word."], [1, "Your hands have."]],
	[["odo", "pip"], [1, "What's the tide doing?"], [0, "Leaving."], [1, "Should I put that on the board?"], [0, "It'll be back before the ink's dry."]],
	[["brann", "tolly"], [1, "Your round."], [0, "It was my round last time."], [1, "Aye. You were good at it."]],
	[["brann", "pip"], [1, "Quiet in here tonight."], [0, "It was."]],
	[["tolly", "odo"], [0, "Forty years I've sat next to you."], [1, "Thirty-nine."], [0, "It feels like forty."]],
	[["wick", "ashe"], [0, "You didn't finish the bottle."], [1, "It tasted of boots."], [0, "It's medicine."], [1, "It's done my boots a lot of good."]],
	[["ashe", "odo"], [1, "Do you miss it? Sitting up?"], [0, "I still wake at four."], [1, "So do I."], [0, "We could be awake on the same bench."]],
	[["bree", "pip"], [1, "Did your goat eat my contract?"], [0, "Which one?"], [1, "The long one."], [0, "Then she's had her tea."]],
	[["odo", "wren"], [0, "What do bees do all winter?"], [1, "Huddle up and shiver."], [0, "Same as us, then."]],
	[["brann", "wren"], [0, "Made you a smoker."], [1, "I've got a smoker."], [0, "Yours leaks."], [1, "...You've been looking at my smoker?"]],
	[["odo", "marta"], [1, "That's three loaves now."], [0, "The gulls have had young."]],
	[["tolly", "ashe"], [0, "Do you ever win at anything?"], [1, "I've outlived everyone I ever lost to."], [0, "...Aye. That counts."]],
	[["brann", "marta"], [1, "You've had soup for lunch all week."], [0, "It's good soup."], [1, "It's the same soup."]]]

# which overheard exchanges wait for something to have happened: index in CHATS -> tag
const CHAT_NEED := {26: "after", 27: "after", 28: "beacon", 29: "ridge", 30: "line", 31: "after", 32: "hollow", 33: "works",
	34: "inn", 35: "inn", 36: "inn", 37: "inn", 38: "inn", 39: "inn", 41: "after"}

# ---- calling on people (v4.7): one a day, in turn, for the pairs whose rounds never cross: [who, who, where, from, till]. A gathering, the
# weather or a day off comes first. Without these Wick and Ashe were never once in the same place, and six more pairs met about once a year
const CALLS := [["wick", "ashe", "hg", 14.0, 16.0], ["odo", "marta", "plaza", 11.0, 13.4], ["brann", "wren", "gdn", 12.0, 14.4], ["ashe", "odo", "qmid", 13.2, 17.0], ["bree", "pip", "plaza", 14.4, 16.4], ["brann", "ashe", "board", 14.0, 16.4],
	["odo", "wren", "bank", 13.4, 16.4], ["tolly", "wick", "pond", 9.5, 12.0], ["bree", "odo", "qmid", 13.4, 16.6], ["marta", "brann", "plaza", 12.0, 13.9], ["fenn", "wick", "hg", 10.0, 12.4], ["wick", "marta", "wellS", 10.0, 12.6]]
const DAY_OFF := {"marta": 3, "brann": 5}      # as REST_DAY, world_core.gd
# the next pair along who are both free: nobody's calling when there's a festival, a fair or a downpour, or if either's on a day off, having a
# birthday, minding the stall, or expected at a gathering within the hour
func call_free(c: Array) -> bool:
	var g: Dictionary = gather_today()
	for id in [c[0], c[1]]:
		if id == G.stall_keeper() or G.is_bday(id) or int(DAY_OFF.get(id, -1)) == int(G.s.day) % 7: return false
		if not g.is_empty() and id in g.who and float(g.t[0]) - 1.0 < float(c[4]) and float(g.t[1]) + 0.4 > float(c[3]): return false
	return true
func call_today() -> Array:
	if G.is_fair() or G.fest_key() != "" or int(G.s.get("wx", 0)) in [1, 2]: return []
	for k in CALLS.size():
		var c: Array = CALLS[(int(G.s.day) * 5 + k) % CALLS.size()]; if call_free(c): return c
	return []
func call_for(id: String, t: float) -> String:
	var c: Array = call_today(); return "" if c.is_empty() else String(c[2]) if id in [c[0], c[1]] and t >= float(c[3]) and t < float(c[4]) else ""

# ---- the week, by day % 7. 0 is the Lantern Fair, 3 is Marta's day off. Shop doors stay open: see the honesty box
const GATHER := {
	1: {"id": "river", "n": "The river morning", "t": [9.0, 11.5], "at": "bank", "who": ["tolly", "odo", "wick"], "join": "Cast in with them"},
	2: {"id": "story", "n": "Story night", "t": [18.0, 20.5], "at": "wellS", "who": ["ashe", "marta", "bree", "wren", "tolly", "fenn"], "join": "Sit down for the story"},
	4: {"id": "garden", "n": "The garden morning", "t": [9.0, 11.5], "at": "gdn", "who": ["wren", "marta", "wick"], "join": "Give them a hand"},
	5: {"id": "cards", "n": "Card night", "t": [18.0, 20.5], "at": "wellE", "who": ["brann", "pip", "odo", "tolly"], "join": "Ask to be dealt in"},
	6: {"id": "picnic", "n": "The Brookside picnic", "t": [11.5, 14.0], "at": "meadow", "who": ["fenn", "bree", "wick", "wren"], "join": "Sit down and eat"}}

const TALES := [
	["The first lamp", "Before there was a village there was a lamp. Somebody hung it on a branch so they could find their way back to a good place to sleep.", "Somebody else saw it. That's all a village is, Ashe says. A lamp, and somebody else seeing it."],
	["The king who counted", "There was a king under the hill who counted everything he owned. He never got to the end, because he always counted himself, and he was never quite sure.", "\"That's Aldric,\" says Tolly. \"That's nobody,\" says Ashe. \"But yes.\""],
	["The woman who sold the wind", "She sold it in knots. One knot for a breeze, two for a gale, and the third she told you never to undo.", "\"What happened when they undid it?\" says Bree. \"They always ask that,\" says Ashe. \"Nobody ever asks what she charged.\""],
	["The oak's bargain", "A girl asked an oak to keep a secret. The oak said it would, if she'd come back every year and tell it another.", "She's very old now, and it knows everything. Ashe doesn't look at anyone while he tells this one."],
	["The bell in the river", "They lost the bell crossing the ford, the year of the flood. On a still night you can hear it, if you don't mind that it's frogs.", "Fenn asks which year. Nobody will tell him."],
	["The two smiths", "Two smiths had one forge and hadn't spoken in nine years. One made a lock, and the other, without a word, made the key.", "\"And then they spoke?\" says Marta. \"No,\" says Ashe. \"But the door opened.\""],
	["The dog who went down", "The first one into the Descent wasn't a hero. It was a dog, after a rabbit. She was gone three days and came back with a card in her mouth.", "\"What was the card?\" Ashe smiles. \"She wouldn't give it up. Good girl.\""],
	["The last boat in", "There's always a last boat in. Somebody stands on the pier until it comes, and doesn't say how long they've been there.", "It's a short one tonight. Everyone looks at the harbour light for a bit, and then somebody passes the pie."]]

# ---------------------------------------------------------------- choosing what to say
func heard(id: String) -> Dictionary:
	if not G.s.has("heard"): G.s["heard"] = {}
	if not G.s.heard.has(id): G.s.heard[id] = {}
	return G.s.heard[id]

func fits(l: Array, id: String, where: String) -> bool:
	for t in String(l[0]).split(" "):
		if not holds(t, id, where): return false
	return true

func is_news(l: Array) -> bool:
	for t in String(l[0]).split(" "):
		if t in NEWS: return true
	return false

# up to n lines for this villager now. News first and once each ("beaten" may come round again); then what suits the
# moment; then anything. Least recently heard wins, so you hear everything before you hear anything twice
func talk(id: String, where: String, n: int, rng: RandomNumberGenerator) -> Array:
	var h: Dictionary = heard(id)
	var out: Array = []
	var pool: Array = []
	var ls: Array = LINES.get(id, [])
	for i in ls.size():
		if not fits(ls[i], id, where): continue
		var k := str(i)
		if is_news(ls[i]):
			if h.has(k) and not (String(ls[i][0]) == "beaten" and int(G.s.day) - int(h[k]) > 6): continue
			pool.append([-1000.0 + rng.randf(), i])
			continue
		var last: float = float(h.get(k, -1))
		var special: bool = String(ls[i][0]) != "" and not String(ls[i][0]).begins_with("h")
		# never heard comes first, the moment's own lines ahead of the general ones; after that, the longest ago
		pool.append([(0.0 if last < 0.0 else 100.0 + last) - (0.6 if special else 0.0) + rng.randf(), i])
	pool.sort_custom(func(a, b): return a[0] < b[0])
	for p in pool:
		if out.size() >= n: break
		if out.size() > 0 and is_news(ls[int(p[1])]): continue      # one piece of news at a time
		if out.size() > 0 and h.has(str(int(p[1]))) and int(G.s.day) - int(h[str(int(p[1]))]) < 14: break   # better one thing new than two again
		h[str(int(p[1]))] = int(G.s.day)
		out.append(String(ls[int(p[1])][1]))
	return out

func hail(id: String) -> String:
	for l in HAILS.get(id, []):
		if holds(String(l[0]), id, "out"): return String(l[1])
	return ""

# ---- gatherings
func gather_today() -> Dictionary:
	if int(G.s.get("wx", 0)) != 0 or G.is_fair(): return {}
	return GATHER.get(int(G.s.day) % 7, {})

func gather_now() -> Dictionary:
	var g := gather_today()
	if g.is_empty() or float(G.s.time) < float(g.t[0]) or float(G.s.time) >= float(g.t[1]): return {}
	return g

func joined() -> bool: return int(G.s.get("gather_day", -1)) == int(G.s.day)

func tale() -> Array:
	var i: int = int(G.s.get("tale_i", 0)) % TALES.size()
	G.s["tale_i"] = i + 1
	return TALES[i]
