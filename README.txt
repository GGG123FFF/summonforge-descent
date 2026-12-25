Engine: run-linux.sh / run-windows.bat expect Godot 4.3 at linux/godot or windows\godot.exe (not in git, too big; get them from the zip or godotengine.org).
Summonforge Descent 4.3.1 - the whole game: farm, village, mine, Descent, and the story from the first morning to the last lamp.
Run: Linux/Deck ./run-linux.sh   Windows run-windows.bat

STEAM DECK STANDALONE BUILD (no editor needed)
- Ready-built: the release zip's steamdeck/ folder holds this version already built. Copy it to the Deck, or run ./deploy_steamdeck.sh.
- Build:  ./build_steamdeck.sh   (Godot 4.3-stable at linux/godot, on PATH, or GODOT=/path; add --get-templates the first time to download
  the 4.3 Linux export templates, checksum-verified). Output: build/steamdeck/SummonforgeDescent.x86_64 (one file, game data embedded) + run.sh + credits.txt.
- Deploy: ./deploy_steamdeck.sh  (DECK=deck@<ip> to override). Copies to ~/Games/SummonforgeDescent on the Deck over SSH and adds it to Steam
  with steamos-add-to-steam. One-time on the Deck: passwd; sudo systemctl enable --now sshd.
- By hand instead: copy build/steamdeck/ to the Deck, then Steam > Add a Non-Steam Game > SummonforgeDescent.x86_64.
- The exported game starts fullscreen (1280x800 shows the 1280x720 game with thin bars), saves to ~/.local/share/godot/app_userdata/,
  and updates itself from Options > Check for updates (v1.6 on): it fetches only the files that changed, builds a new
  executable next to the old one, makes sure it starts, and swaps them. The old one is kept as SummonforgeDescent.x86_64.previous.
Title screen: Continue, New game (asks before replacing your save), Options (music, fullscreen, controls, set buttons), Extras (combat arena, art browser), Quit.
First launch shows the CONTROLLER LAYOUT card (Steam Deck / Xbox): A, Enter or click keeps it, Y sets buttons one by one, X resets. F2 reopens it any time (View/Back is now the backpack).
Pad (v0.54): A interact, X attack with the weapon in hand (sword swings, bow shoots), Y block / parry, B dodge (back in menus), LB / RB previous / next hotbar slot, LT / RT previous / next hotbar row, View/Back the backpack, L3 lock-on / Cloudwing, R3 next element (skips the tutorial), Start menu.
Keyboard: F/E interact, J attack, V block, Space dodge, mouse wheel or 1-0 pick a slot, Tab / Shift+Tab change row, I backpack, Q next element, K skip the tutorial, Enter/Space/click advance dialogue.
Backpack: 30 slots in three rows of ten (Marta sells a fourth row). The live row is your hotbar. On the backpack screen: A picks up / puts down, hold A for half a stack, LB / RB one at a time while holding, Y sorts, X eats, the bin throws away. If the bag is full, new finds drop at your feet and are picked up once there's room.

WORLD
- Walk with stick/WASD. Interact = A or F, or click the yellow prompt pill. Start/R = pause menu (bag, map, journal, totem, build, look, options, save and quit).
- FARM: face a plot and press Interact: till, plant, water, harvest (one button, it picks the right step). Q/R3, keys 1-6 or clicking the hotbar changes seed or sprinkler.
  Sleep in your bed (go in through the house door and walk onto it from the side; it asks). In bed by midnight and you wake with full energy; after that it's a quarter less an hour, and at 2am you pass out. Only watered crops grow. Ship crops at the bin.
- DANI wanders the meadow east of the field. Talk to her: 150g hires her to water every planted row each night.
- VILLAGE (south): Marta (seeds), Brann (sell ore, Whetstone +5% damage, Plates +1 health), Wick, Ashe, Tolly. Talk once a day, gift a crop once a day.
  3 hearts and they give you seeds. Their lines change as you beat guardians.
- MINE (mountain door, top): floors with foes and ore rocks. Hit rocks for ore, sell to Brann.
- STORY: follow the yellow objective bar. Chapter 1: find the Ember circle in the wilds (east of the farm), watch the pillars, step on them in order.
  That wakes Ember and opens the DESCENT gate below the village. Other circles give Tide, Gale, Stone. Floors 5/10/15/20 = Aldric, Veyra, Thornmother, Vazgul.
- A fight ends when you clear the floor; dying costs 10% gold. Combat is the same Zelda-style engine as the arena test.
Esc in a fight = leave. Real art now in the world AND fights: villagers, hero, Dani (her own art), crops, soil, buildings, trees, ground tiles, mine, foes and guardians. Crops: turnip, potato, glowcap, ember, pumpkin. Chapters 2-5 not in yet.

ANIMALS AND FISHING (new)
- Animal pen east of the field. You start with one hen. Marta sells feed (10g for 5), bigger paddocks (6 -> 12 -> 20 animals) and animals in many colours, adult or young (young cost 55% and grow up in 3 days): hen, duck, sheep, pig, goat, cow, highland cow, ostrich, horse. Horses and ostriches are rideable (Interact to climb on, again to hop down).
- Walk up to an animal: Interact feeds it (needs feed), a fed animal makes an egg / wool / truffle / milk overnight, then Interact collects it (yellow ! over its head). Pet once a day.
- Products and fish sell at the shipping stall with your crops, and can be given as gifts.
- Fishing: stand on the shore of the village pond and press Interact. Wait for the red "!" and press Interact at once, then press Interact again when the marker is in the green zone (bigger fish need 2-3 hits). Each cast takes 20 game minutes. Goldfin sells for 400g.

FARM DEPTH (new)
- 28-day year: 7-day seasons (Spring/Summer/Autumn/Winter). Crops only plant in season and wither when the season ends. Glowcap grows all year; glowcap and ember regrow after harvest.
- Energy bar: tilling, planting, watering and harvesting cost energy. Sleep to refill. A better house and furniture raise it.
- Brann upgrades your hoe and watering can (copper, iron, gold) for gold and ore: cheaper actions, better quality, and iron+ cans water the neighbouring plot too.
- Silver and gold quality crops sell for more. Marta sells sprinklers (150g + 1 ore): select with Q, place on a tilled empty plot, they water the 8 plots around them each night.
- Weather: rain waters everything, storms and winter snow do not help crops. The shipping bin now pays (x1.2) at dawn.
- Dani has three tiers: Waterer 150g, Harvester 400g, Planter 800g, with a daily wage.
- Your house door: upgrade to Homestead/Manor, buy furniture for comfort (more energy). Pause > Build places decor on the farm. Pause > Change look picks body, skin, outfit and hair colour.
- Totems: one walks with you, and it's always there in a fight. Fighting fills the ring under your hearts; when it's full, hold the element button (R3) or press G to call it.
  Summoner: a spirit ally / three of them. Knight: more hearts and damage / nothing gets through. Fox-fire Mage: burning arrows, quick rolls / a ring of fire. Thorn Warden: slow healing / holds everything near you.
  Change it from the pause menu or in the Hall of Totems (the temple), where each can also be deepened once. The altar fills its charge once a day when all four circles are awake.

VILLAGE (new)
- Birthdays (Dani 5, Tolly 9, Ashe 12, Wick 16, Marta 19, Brann 24 of each 28-day year): gifts count triple. Last day of each season is the Lantern Fair: gifts x2 and the bin pays +25%.
- Help Wanted board (village, by the campfire road): 3 daily requests; deliver for gold and friendship. Collections journal with gold milestones. Seasonal fish.

DESCENT (new)
- 8 realms of 5 floors (Cinder Stair, Drowned Cellars, Rootvault, Emberdeep, Frostbound Crypt, Sunken Grotto, Arcane Sanctum, Echoing Deep), each with its own ground and foes; guardians every 5th floor up to 40.
- After the four Forge guardians: Outer Lands expeditions at the Descent gate (Frostmere Reach, Sunscar Dunes, Drownfen, Greyspine Peaks), each with a guardian and a prize.
- Fights now have enemy behaviour (sleepers, retreat and return, surround) and floor modifiers (Swarm, Champions, Bountiful, Frail, Quiet).

SIX GAPS CLOSED (this build)
- Six rune circles: the two new ECHO circles (south-east wilds) take five pillars each and give 300 gold and 3 ember seeds.
- Real totem hero sprites in fights (Summoner wizard, Knight that levels up with each guardian, Fox-mage, Thorn Warden on a bear), no more colour tint.
- Walk-in rooms: your house (bed, wardrobe, your furniture shows up), Marta's market, the smithy, the healer's and the elder's house. Walk to a door, Interact, talk to the keeper inside, step out through the bottom door.
- Hand-built dungeon maps: six layouts with solid pillars, crates, barrels and statues from the web dungeon prop set, floor clutter, arrows stop on props. Greyspine Peaks has cliff ledges and two high-ground terraces (+25% damage).
- Free-roam wilds combat: monsters wander the eastern wilds, notice you, chase and wind up. Attack (J / X / A-on-pad) swings the sword in the open world, hearts show near the wilds, blackout sends you home (-10% gold).
- Cloudwing: after Old Greytusk falls, Elder Ashe sells one for 1800g. M (or L3) toggles flight in the open world: 1.9x speed, flies over trees, cannot go indoors or farm while flying.
Still missing: chapters 2-5, arena (wave/royale), UI skin, music, furniture placement mode, richer build mode.

SECOND PASS (this build)
- FURNITURE PLACEMENT: house bed menu > Rearrange furniture. Pick a piece, move it with the stick/WASD, Interact to place, Attack to cancel. Pause > Build > Move a placed piece does the same for outdoor decor.
- DUNGEON GENERATOR: descent floors, mine floors and the Frostmere/Sunscar/Drownfen expeditions are now 4-6 rooms joined by corridors with solid walls, clutter and props. Foes sleep until they see you, path round walls and only shoot with a clear line. Guardian floors and Greyspine Peaks keep their hand-built arenas.
- WILDS ROLL AND PARRY: Roll (Space / A / RT) dodges with invulnerability; a roll started during a foe's wind-up is a perfect dodge (3s of quick, stronger swings). Hold Block (V / LB / LT) to block hits from the front; blocking right as the foe swings is a parry (stuns it, damages it, quick swings).
- MUSIC: the 22 supplied MIDI tracks, rendered to OGG: farm and village, mine, dungeon and boss tracks, shop and house rooms, Cloudwing flight. Pause > Music toggles it.
- UI SKIN: the web game's brass-on-teal panels for the HUD, menus, dialogue and prompts.
Still missing: chapters 2-5 and the arena (wave/royale).


GAME-FEEL PASS (this build)
- Real title screen with Continue / New game (with confirmation) / Options / Extras / Quit, and its own music.
- New HUD: clock, day, season and weather, coin and ore counts, energy bar; a seed hotbar at the bottom; a compact GOAL panel with an arrow at the screen edge pointing to your goal, with distance.
- Pause menu: Bag (icon grid), Map (whole world, you, your goal, which rune circles are awake), Journal (goal plus a tip), Options (music, fullscreen, controls page, set buttons, save now).
- Autosaves every 2 minutes and whenever you walk into a building; "Saved" shows bottom right. Warning at 22:00 to head to bed.
- World: soft edges between grass zones, stone kerbs round the village paving, a proper pond (shore, lily pads, reeds, boat), one Help Wanted board, the Echo circles moved to their own glade east of the village, and wild monsters kept out of the village.
- Fights: panel HUD (hearts, floor and foes left, element wheel), Start/R pauses (Resume, Controls, Leave the fight), and a Victory / Defeated card at the end.
- The debug "Last input" line is gone from normal play; it only shows while setting buttons.


STARDEW VALLEY SYSTEMS PASS (this build)
- Skills: Farming, Foraging, Fishing, Mining, Combat, levels 1-10, same XP curve as the web build, with perks (Farming = cheaper energy + better quality, Foraging = double finds, Fishing = wider catch zone, Mining = extra ore, Combat = +1 health per 3 levels).
- Foraging: 8 seasonal finds spawn each morning around the farm and wilds, plus 5 berry bushes that refill every 3 days.
- Eating: open the Bag, move to any food item and press Interact to eat it for energy.
- Artisan goods: build a Preserves Jar or a Keg, fill it with a crop, collect jam or juice a day or two later.
- Mailbox: a letter every morning with tomorrow's forecast, birthday and fair reminders.
- Tabbed pause menu: Bag / Skills / Social (hearts, birthdays, gifts) / Calendar (whole year) / Map.
- End-of-day summary screen after you sleep: what shipped, for how much, and the day's news.
- Full comparison and remaining ideas (crafting, resource gathering, chests, gift tastes, mine depth structure, festivals, marriage arc, tool hotbar, day-length option) written up in the project doc summonforge-stardew-audit.md.

REAL ART PASS (this build) - replacing placeholder shapes with the web build's actual pixel art
- Dungeon walls and floors: the generated room-and-corridor dungeons now draw the web build's real per-realm tilesets (Cinder Stair's own set, plus the mosaic set shared by the other seven realms), picked tile-by-tile the same way the web build did, instead of flat shaded rectangles.
- Mountain and Old Mine: the farm's north cliff and mine entrance were a flat grey triangle; it's now the web build's hand-drawn pixel cliff face with a timber-framed adit, rail tracks, grass lip and boulders at its foot.
- Standing rule going forward: no more flat-shape placeholders where the web build (or a faithful pixel-art port of it) has real art to draw instead.

FARM / VILLAGE SEPARATION (this build)
- The farm and the village now have a real boundary: a wooden fence runs along the south edge of the farm, with a signed gate ("Hearthfield") over the one paved road through to the village. You can no longer just wander across the line anywhere - you walk through the gate.
- Music already changed at this line (farm track vs village track); now there's something to see and walk through as well.

AREAS, MOUNTAIN PASS AND BORDERS (this build)
- The farm and the village are now separate areas. A forest wall runs between them with one gate on each side: stand at the arch and press Interact to walk down to Lanternrest village or back up to Hearthfield farm (screen fade, the goal arrow points you to the right gate).
- The mine is no longer a rock on the farm. A cliff trail with steps climbs the cliff at the north of the farm; Interact at its foot to enter the Mountain Pass, a screen of its own with a winding trail up a rock face to the old mine door. Climb back down at the bottom of the trail.
- The old floating mine sprite that was drawn over the new cliff is gone.
- Borders: a snow-capped mountain range now fills the north edge, and the west, east and south edges of the world and the wall between the areas are dense forest with hedge and posts instead of bare grass.

FONTS, BUILD MODE, LONG PASS, CHAPTERS 2-4 (30 Nov)
- Fonts: Barlow Semi Condensed for all UI text, Grenze Gotisch for titles (art/fonts/).
- Build mode (bed menu / build key): new "Lay fence / cobble path / dirt path" entries. Pick one, then walk and HOLD Interact to lay a piece on the 32px cell in front of you (fence 6g, cobble 5g, dirt 3g). Attack or Cancel stops. Fences are solid and join up automatically. "Remove nearest" refunds half. Fence and path pieces do not count toward the 40 decor limit (cap 400).
- Mountain pass is now a long scrolling climb (about 1800px): four wandering mountain goats (pet them), three ore veins (once per day each), a wayside shrine (restores energy once a day), a lookout board with lore, an eagle overhead, snow near the top, and the mine door at the head.
- Story: chapters 2-4 now play when each guardian falls (Aldric -> Chapter 2 The Drowned Totem, Veyra -> Chapter 3 The Gale Road, Thornmother -> Chapter 4 The Stone Heart), each with gold and a pointer to the next element circle. The Tide, Gale and Stone circles stay silent until their chapter. Vazgul -> Chapter 5 The Last Calling (the ending).
- Self-tests: world 183, combat 48.

CRAFTLAND ART (30 Nov, Jon's new HQ packs)
- Village: Market, Smithy, Healer and Elder's house now use the Craftland Town buildings (art/cl_bld.png). Doors and labels moved to match.
- Mine: floors use Craftland cave rubble walls and cobble ground (art/cl_mine.png); ore rocks use the Craftland gold/silver/stone rocks (art/cl_minev.png); the pass mine door is the Craftland timber adit; pass ore veins use the gold rock (grey once picked clean).
- Sheets also copied in: cl_terr.png (town terrain). Not yet used: Crystal Cave pack, 16x16 dungeon wall pack, Caves & Rails (duplicate zip uploaded twice).

LATER 30 NOV PASSES
- Farm: Craftland house, barn, coop, well; Craftland grass, trees and fruit trees; turnip, potato and ember crops use Craftland crop art (pumpkin/glowcap keep the old art, no match in the packs).
- Room interiors (Market/Smithy/Healer/Elder) use Craftland floors and walls.
- Mine: Craftland carts, brackets and rocks; floors 10+ switch to the Crystal Cave pack (glowing crystal rocks and tall crystals).
- Mine entrance: new rubble cliff face, timber adit, rails, carts and a worked-ground apron; the road leads up to the mountain pass.
- Lost Temple: its own walled area east of the farm with a gate, purple cobble and ruins; hostile monsters are confined there, so the farm and village are safe.
- Village: logical road network (cobble roads, dirt lanes) and villagers who walk daily routines between nodes.
- Gates: new Craftland gate on the farm/village/temple crossings, plus a south town gate (Cinder Stair road).
- Not done: arena (wave/royale) modes, separate Descent/Cinder Stair area, more farm props.

GROUND / LOOK PASS (30 Nov, matching the reference screenshot)
- Ground now uses the Craftland Terrain autotile sheet properly: flat grass, orange-tinted sand paths with soft grass-over edges and corners (roads, lanes, plaza, mine apron), built from art/cl_ground.png.
- Farm terrace: rock-face cliff with a sand ramp on the northern foothills (solid except the ramp).
- Atmosphere: soft vignette, warm tint and drifting fireflies outdoors.
- Not done yet: pond with sand shore, more cliff terraces (village/temple), stairs pieces, restyling the older non-Craftland pieces (windmill, signs, mailbox, characters).

MINER'S CAMP, BIGGER MINE, VILLAGE LAYOUT (30 Nov)
- Pass: a second timber door on the left of the trail (halfway up) leads to the Miner's Camp, a lamplit cave workshop.
- Camp ledger: claim the camp (600g), then upgrade (1800g + 30 ore, 5000g + 80 ore). Unclaimed, the furnace, bench and cart are rusted. Ledger also gives a free full-energy rest once a day.
- Furnace: 3 ore -> 1 bar (tier 2: bulk 15 ore -> 5 bars; tier 3: smelt all). Brann pays 70g a bar.
- Workbench: Miner's tonic (1 bar, +40 energy); tier 2 Keen Edge (4 bars, +1 whetstone rank); tier 3 Crystal Lantern (10 bars, +1 ore every mine floor).
- Mine cart: ride to floor 1, any multiple of 5 you have cleared, or the deepest floor.
- Mine floors: 6-8 rooms instead of 4, up to 7 foes. (Still one screen per floor; a scrolling, truly large floor is not built yet.)
- Mine mouth: dark cave holes, mushrooms, foxgloves, pines and rocks around the entrance.
- Village: ring road (main street, west and east sides, south street) plus the central avenue, with eight townsfolk houses (Craftland Houses sheet) around the blocks.

SCROLLING MINE, VILLAGE DRESSING (30 Nov, later)
- Mine floors are now large (84x48 tiles, about 2700x1500 px): 12-16 rooms joined by corridors, 6-14 foes, 11+ ore rocks. The camera follows you. A minimap (top right) shows rooms, foes (red), ore (gold) and you; an arrow points to the nearest foe when none is on screen.
- Village: Craftland lamp posts along the ring road and plaza, benches, and three vegetable gardens with hedges. No fountains (the packs have no fountain art; the old well stays).

FOUNTAINS
No pack has a ready-made fountain, so three stone-basin fountains (CLT cobble slab + water + ring disc + column, animated spray) stand on the plaza. Solid.

DOOR STEPPING-STONES
Flagstones and pebbles (cut from the Craftland town cobble slabs) run from every house/barn/mill door down to the nearest road. Skipped when the door is already on a road.

FRONTS
Farm house and barn were blank wall pieces; the pack door/window pieces are now composited on (cl_front.png).

FARM EDITOR, FENCES, DECOR POLISH
- Interact at the house -> Build -> "Open the FARM EDITOR". Grid overlay on the farm; cursor by stick/WASD or mouse.
  Place = Interact / left click (hold to paint). Erase = Attack / right click (refund half). Palette = Block (back) / Next element (forward). Exit = Lock-on / Esc.
  Palette: Move, Erase, Fence, Cobble path, Brick path, and 10 decor pieces. Limits: 400 fence/path pieces, 40 decor.
- Fences are now the Craftland wooden fence (posts + rails, joined to neighbours). The crop field and paddocks use it too.
- Decor (pine, boulder, stump, log, tufts, signposts) now uses Craftland crop-sheet art; old a11_ props were aliased to it.

LOW-RES REPLACEMENTS
Gates (town + temple) -> Craftland mine adit; pass rock face -> Craftland cliff tiles; pond -> Craftland pool (no boat/pads); shipping bin -> Craftland chest; mailbox, notice board, shrine, windmill -> Craftland pieces (windmill is now a log-store hut: no windmill exists in the packs).

TINY FARM RPG (EmanuelleDev)
Windmill, mailbox, notice board, shipping box, fountains (animated), pond canoe, element-circle pedestals, pass shrine statue, Lost Temple gate (root portal) and the Descent gate (stairs) now use the Farm RPG - Tiny Asset Pack (All in One), drawn at 2x.
Animals and character sprites already came from the Farm RPG pack's earlier free sheets (art/an, art/chars).
LICENCE: credit "EmanuelleDev" (emanuelledev.itch.io) in your game credits; the pack may not be resold or redistributed as assets, even modified.

TEMPLE + TOOLS PASS (Tiny Farm RPG)
- Temple gate: a paved gap in the rock wall between two stone columns (no more side-on arch).
- Lost Temple: circles spread to use the full width, a paved processional avenue from the gate lined with stone columns,
  scattered broken columns, and a central rune altar that lights up as you wake each circle.
- Characters rebuilt from the full pack's layered PNGs (all 160 looks): walk, idle, run, hurt, death, sword (baked),
  hoe/pickaxe, axe/sickle, shovel, watering, fishing (cast/wait/bite/reel/catch), petting, pick-up.
- Tool bar (bottom left): AUTO, Hoe, Watering can, Sickle, Axe, Pickaxe, Fishing rod. Q / E (or the Bow button) cycles; click a slot to pick.
  AUTO keeps the old one-button farming. A specific tool only does its own job (the hoe won't water, etc.).
  Hoe and can icons + animations follow your tool upgrades (wood, copper, iron, gold).
- Every farm action now plays its animation: till, water, harvest (sickle), plant / forage / berries (pick-up), pet, fish, catch.
  Axe chops placed stumps/logs/pines into firewood gold; Pickaxe breaks placed boulders/ore rocks for ore.

BIGGER TEMPLE, VILLAGERS, RIDING, SHOVEL, BUG NET, ANIMAL LIFE
- The map now runs to x 3520 east of the farm for the Lost Temple only (village stops at 2560 behind forest). The temple is 1560 x 990
  instead of 600 x 990: circles at (2330,520) (3050,520) (3050,1080) (2330,1080), a long columned avenue, altar mid-way, guardian statue at the far end.
- Villagers rebuilt from the pack: Brann = the premade blacksmith; Marta (cook), Elder Ashe (wizard), Wick (elf), Tolly (pirate) built from the layered parts.
- Horse riding uses the pack's riding animations (rider + saddled horse, idle / walk / gallop).
- Tool bar now has Shovel and Bug net. Soft dirt mounds appear on the farm each morning: dig them for seeds, ore, coins or forage.
  Butterflies flutter around the farm by day (moths at night, none in winter): catch them with the net and sell them (35-140g).
- Cows, pigs, sheep and goats graze (eat animation) when idle and lie down to sleep at night.

WHOLE-FARM EDITING AND TILLING
- Farm editor: press B anywhere on the farm, or Pause menu -> "Farm editor (B)" (still also in Build). The grid covers the whole farm, field included.
- On first load the farm's own fruit trees, rocks, flowers, stump and the crop-field fence become ordinary editable pieces
  (move, erase, re-place). New palette pieces: apple, cherry and pear trees, big rock, mossy rock. Decor limit raised to 80.
- Trees, rocks and stumps you place are solid; tufts and flowers are not.
- Tilling: pick the HOE and you can till any open grass square on the farm (48 px squares). Squares you can till are outlined around you.
  Not allowed: roads and paths, buildings and their door paths, paddocks, fences, trees/decor, the shipping bin, the house door.
  AUTO still only breaks new ground inside the old field, so walking around never prompts "Till the soil"; planting, watering and harvesting work on any tilled square.

GATEWAYS
- The timber frame gates are gone. Farm <-> village: a gap in a low dry-stone wall (Tiny Farm RPG stone fence) with stone pillars,
  street lamps that light at dusk, a dirt lane cut through the forest band, and a wooden signpost. Same style at the town's south gate.
- The forest-edge hedge (it had turned into a row of grey sign plaques) is now the same stone wall with grass tufts.
- The big grey-kerbed dirt pad by the farm gate is now a short track lined up with the gate; the farm signpost moved off the mill path.

FARM ROAD
- A dirt road now runs from your front door down the west side of the farm, along below the barn, coop and mill, to the gate,
  and on through the forest to the village (same soft-edged ground as the village roads; stepping stones from each door meet it).
- The lane through the forest band has a proper forest floor: shaded grass, soft path edges, tufts, and trees overhanging the sides.
- Trees no longer grow on any road or lane.

FOREST LANE (softer)
The lane through the trees now bends gently, sits in a wavy daylight clearing (no dark shading, no square edges), and the path meets the gate pillars with soft grass edges.

FOREST FLOOR
All forests (between farm and village, map edges, beside the temple) now have a shaded grass floor with undergrowth under the trees instead of a flat dark fill, so no black gaps show between trunks. It fades to normal grass at the forest edge.

FIXES + ART + CINDER STAIR + FARM BUILDINGS (30 Nov, 13:30)
- Mine/descent rendering bug fixed: flipped sprites reset the camera offset, so the hero (and many foes) were drawn off-screen in scrolling floors.
- Foe pathing: solid props now count as walls for route-finding, foes avoid props on their straight line, a stuck foe follows the route map and slides sideways,
  and level generation drops any prop that would seal a corridor. New test: foes reach the hero on six big mine floors.
- Pack art: pumpkin and glowcap crops, all seed/crop icons, forage icons, berry bushes, sprinkler and feed icons.
- Foes: the mine uses Tiny Farm slimes (grunts), archer goblins, spear goblins / myconids (brutes) and big slimes (bosses), changing colour every 5 floors.
  Descent realms and the far lands use them for grunts, archers and brutes too. Named guardians keep their own art (the pack has no boss-sized foes).
- Cinder Stair: a real area south of the town wall (map now 3500 tall). Burnt ravine with rock walls, a winding stone stair road, lava fissures,
  braziers, broken columns, rising embers and a gargoyle, down to the Descent gate cut into the cliff at the bottom.
- Farm buildings from the pack: barn, silo, chicken coop, greenhouse and stable (plus the windmill).
- Farm editor: new "Move a building" tool (barn, silo, coop, mill, greenhouse, stable). Pick it, point at a building, Interact to lift, move, Interact to set down (Attack cancels). Red outline = won't fit.
