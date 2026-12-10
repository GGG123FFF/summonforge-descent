# Summonforge Descent - code map

Read this first. Find things with `grep -n 'func name' project/*.gd`, then read ~60 lines around the hit - never read a whole file. Line numbers below were true at v0.41.3 and drift; the section names don't.

## Files (project/)

| file | what | ~lines |
|---|---|---|
| world_core.gd | THE GAME: overworld data, logic, input, process loop, drawing, HUD, panels | 7494 |
| world.gd | test layer ONLY: extends world_core. `_setup_shot()` presets (--shot=name) and `run_tests()` (--selftest, ~1900 checks in one function; use unique local names). The scene attaches this file. | 2232 |
| g.gd | autoload G: save state `G.s`, all data tables (crops, fish, dishes, pets, villagers, heart events, achievements), economy rules | 2761 |
| combat.gd | combat scene (Descent floors, bosses) + its own --selftest | 2442 |
| cards.gd | the card table: Summonforge (the web card game) played natively vs a villager. Rules engine, villager AI, board drawing, mouse+pad input, its own --selftest (34 checks incl. 60 AI-vs-AI games) and --shot=board/pick/hand. Data+art: art/cards/cards.json + <id>.png (exported from the web build by a script, 87 cards: 5 starter decks + tokens). Entry: npc_menu "Play a hand of Summonforge" -> world_core card_table(id). Prize/decks: G.CARD_RIVALS, G.CARD_PRIZE, G.card_reward. | 800 |
| hub.gd | title screen, options, in-game updater (stage_dir/copy_tree/write_helper/updtest) + its own --selftest | 659 |
| art.gd | autoload Art: atlas lookups, Art.piece/person/panel/button | 542 |
| save.gd | autoload Save | 93 |
| inp.gd | autoload Inp (keyboard/pad) | 292 |
| mus.gd | autoload Mus | 83 |
| sfx.gd | autoload Sfx | 62 |

## world_core.gd sections (in file order)

- npc helpers
- targets
- interaction
- free-roam combat in the wilds + the Cloudwing
- placement mode (move furniture indoors, decor outdoors)
- FARM EDITOR
- Stardew-style layer (world side)
- interiors (walk-in rooms drawn on a fixed screen)
- the miner's camp: a safe cave workshop (buy, then upgrade), a forge, a bench and the mine cart
- the barn (upgrade and house animals) and the companion stable
- the wider valley
- Harbour Lantern and Lantern Isle (pack water, planks, boat and ripples)
- the Adventurers' Guild: contracts, ranks, guildmaster Pip
- secrets: the root cellar, the wishing well, the moon pool
- npc menus
- fishing
- dialogue / menu
- cutscenes
- rune puzzle
- process
- autosave
- full-screen panels: bag, map, controls
- drawing
- borders, range, gates and the pass
- HUD pieces

## Where to look for common jobs
- Something draws in the wrong order: the y-sort queue `ds` in `_draw()` (grep `ds.append`, `SIDE_KINDS`). Things not queued there draw immediately, under everything. Each item sorts on its BASE y.
- Something is walkable/blocked wrongly: `_build_solids()` (rect `solids`, circle `rounds`) and `blocked()`.
- HUD / quickbar: `draw_quickbar`, `hb_pitch`, `hb_x0` (fits 1280 wide; resize safe for any item count).
- Game data / balance: g.gd (`G.SEASON_DAYS`, `CROPS`, `FISH`, `DISHES`, `PET_*`, `HEART_EVENTS`, `BDAYS`).
- Updater: hub.gd (`_on_zip_done`, `copy_tree`, `same_file`, `write_helper`, `upd_report`).
- A new screenshot preset: `_setup_shot()` in world.gd (add a `"name":` arm).

## Test and ship loop
```
GD=/home/claude/tools/Godot_v4.3-stable_linux.x86_64   # from /home/claude/summonforge-descent/project
timeout 170 $GD --headless --path . res://world.tscn --quit-after 60 -- --selftest   # 992 PASS / 0 FAIL at v0.42.0
timeout 120 $GD --headless --path . res://combat.tscn --quit-after 60 -- --selftest  # 84/0
timeout 120 $GD --headless --path . res://hub.tscn --quit-after 30 -- --selftest     # 129/0
timeout 170 $GD --headless --path . res://cards.tscn --quit-after 600 -- --selftest # 34/0 (card table)
```
Count with `grep -c '^PASS'` / `'^FAIL'`. Screenshot: `xvfb-run -a -s "-screen 0 1280x720x24" $GD --rendering-driver opengl3 --path . res://world.tscn -- --shot=<name>`. Delete shot_*.png and .godot before zipping.

## GDScript gotchas that have cost time
Lambdas capture by value (use plain locals). No `a ? b : c`. `draw_circle(pos, r, col)` only. "Already declared in this scope" in run_tests: use unique names. JSON reload turns ints into floats. core cannot call functions defined in world.gd except via `call("name")`.
