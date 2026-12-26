# Summonforge Descent - code map

Read this first. Find things with `grep -n 'func name' project/*.gd`, then read ~60 lines around the hit - never read a whole file. Line numbers below were true at v0.41.3 and drift; the section names don't.

## Files (project/)

| file | what | ~lines |
|---|---|---|
| world_core.gd | THE GAME: overworld data, logic, input, process loop, drawing, HUD, panels | 8890 |
| ground_chunk.gd | v0.55: one 512px square of still ground, drawn once into a SubViewport by `draw_chunk` in world_core | 10 |
| world_valley.gd | v0.44 "beyond the hedge": Thistledown Pasture, the Old Quarry (off the pass), the Old Seed House, the Journal tab. Extends world_core and overrides its `vx_*` hooks (grep `hooks for world_valley.gd` in core: every hook is an empty stand-in there). Also overrides `_build_solids`, `room_pieces`, `audit_points` via super(). | 683 |
| stories.gd | autoload St: storylines (STORIES/ORDER). Stage kinds talk/bring/visit/count/flag/wait; `count` may read a live G function (`"live"`). Hooks: `St.bump(key)`, `St.on_visit(room)`, `St.refresh()`, `St.day_tick(news)` (offers by letter), `St.npc_option/npc_act` (villager menu "Story"), `St.journal()`. State in `G.s.story`. | 301 |
| scenes.gd | autoload Sc (v0.46): the scene engine. `SCENES` table (trig enter/morning/hour, at, hours, seasons, wx, hearts, flag, chance, once/per, cast, lines, fx) or a `make` function (births, Wick's check-up). `Sc.due(trig, room)`, `Sc.apply(d)`. Played by world_valley.gd `scene_play` (from `vx_tick` and `vx_scene_enter`). State in `G.s.scenes`, births in `G.s.births`. | 230 |
| world_land.gd | v0.51 "the remade valley": sits between world_core and world_valley and overrides core's `lx_*` hooks (grep `hooks for world_land.gd` in core). Owns the land shape: the Hearth river (`RIVER` control points, `river_d`, `in_water`), waterfall, timber bridge (`BRIDGE`), ford (`FORD`), the farm duck pond, extra lanes (`FARM_LANES`/`VILLAGE_LANES`/`BROOK_LANES` via `lx_roads`), the paved high street (`paved`), Brookside (`BROOKSIDE`, `HILL` + Fenn's observatory `OBS_*`, standing stones `STONES_C`, boathouse, meadow), hand-placed groves and set dressing (`GROVES`, `*_DECO`), the ragged forest edges and farm hedgerow (`build_fringe`), and the Cinder Stair's ground (`lx_cinder`, wandering walls `cin_x0/cin_x1`, `lava_pools`, `MARSH`). | 640 |
| world_wood.gd | v0.60: friends' homes (`HOME_DOORS`, `HOME_ROOMS`) and Thornwood (`TH_*`). Extends world_valley, overrides the same `vx_*` hooks | 560 |
| world_cove.gd | v0.61: Tidal Cove (`CV_*`) and the sea cave (`SC_*`). Extends world_wood | 480 |
| folk.gd | autoload Fk (v0.62): every word the villagers say day to day (`LINES`, `HAILS`, `CHATS`, `TALES`) and the week's gatherings (`GATHER`) | 520 |
| world_folk.gd | v0.62: overheard chats (`chat_tick`) and gatherings (`gather_*`). Extends world_cove | 170 |
| world_quay.gd | v1.0: what you do at Lantern Quay (`wq:*` targets): fish market, lighthouse, Odo's boat, dusk sails. Extends world_folk | 140 |
| world_end.gd | v1.0: the ending (`start_ending`, `finale_choice`, `finale_two`, `credit_lines`) and `stage_all`, which stands the whole village in a ring (also the wedding). Extends world_quay | 170 |
| transit.gd | autoload Tr (v0.60): the one screen transition. `Tr.go(swap, kind, at)`, `Tr.scene(path, kind)`, `Tr.busy()`, `Tr.finish()` | 130 |
| world_reach.gd | v1.1: Highland Ridge and Sunken Hollow (zones "ridge", "hollow"; rooms "fallcave", "choir"), their ways in and out, seams, lamps puzzle, sledge and ladder (`glide_go`). Extends world_end | 640 |
| world_works.gd | v1.1: works board, Long Table, lamp hooks, small days, vow stone, the Skerry, later-story scenes, the pin, "who's where" map page. Extends world_reach | 560 |
| world_dig.gd | v1.5: the Old Quarry as a zone (`OG_*`), the carvers' room, block tram, banker bench, "The Eighth Stone", the shipping bin (`draw_bin`), and where a fishing line lands (`cast_water`, `cast_spot`). Extends world_works | 620 |
| world_waste.gd | v1.6: the Amber Waste as a zone (`AW_*`), the Great Dome ("dome") and the Hall of Noon ("noon"), Salt Road and Glass Stair, the dig and the sun floor, Saltmarket, glass bench, the heat, "A Price Agreed". Extends world_dig | 640 |
| world_shed.gd | v1.6: inside the old boathouse ("boathouse"), "Under the Sheet", Tolly's boat on the river, Sefa in the dome. Extends world_waste | 150 |
| world_ear.gd | v1.7: what you can hear: `ground_kind` (footsteps), `place_beds` (the loops for where you are), `tool_sound` (what a tool hit). Extends world_shed | 130 |
| world_edit.gd | v1.8: the farm editor (overrides core's `ed_*`): tabs, strokes and undo, areas, copy. Extends world_ear | 330 |
| world_pass.gd | v2.0: the Mountain Pass (`MP_*`): four terraces, the hoist, goats, the goat ledge, spyglass, plunge pool. Extends world_edit | 380 |
| world_wild.gd | v2.9: wild animals everywhere (`BEASTS`, `HOMES`, `fauna`), the field guide, feeding tables. Extends world_temple | 350 |
| world_hart.gd | v2.9: the Hartwood (`HT_*`), the white hart, the hart's hall ("harthall"). Extends world_wild | 400 |
| world_town.gd | v3.1: Lower Town: the Last Lamp (room "inn"), the Bell House, the tailor, three doors to knock at. Extends world_hart | 215 |
| world_fen.gd | v3.4: the Hollow Fen as a zone (`FE_*`): the lamp road, wisps, mist, the lamp house, the punt. Extends world_town | 300 |
| world_acre.gd | v3.5: more farm. The Long Acre (`AC*`, in the old wood east of the farm) and the Winterless (`VL_*`, area "vale", `VMAP`). Extends world_fen | 302 |
| world_under.gd | v3.5: the Underwood (`UW_*`), the mushroom caves, zone "under". Extends world_acre | 194 |
| world_tale.gd | v3.7: the main story told to your face: guardians' goodbyes (`FAREWELL`, `chapter_check`), circles waking (`awaken`, the four puzzles), Quiet Hearth suppers (`C2_SAY`), lending a hand (`hand_*`). Extends world_under | 265 |
| world_pick.gd | v3.8: storylines that ask you something (`PICKS`, `PICK_TOLD`), and what there is to show for it. Extends world_tale; world_fest.gd extends this | 178 |
| world_fest.gd | v4.0: the four big festivals as things you do, and the first morning of each season. Extends world_pick; world_year.gd extends this | 385 |
| world_year.gd | v4.1: autumn and winter: the oak and who shares a stove (`lodge`), a story a night at the inn (`TALES`), the white night on the pass (`wn_*`). Extends world_fest; world_make.gd extends this | 410 |
| world_make.gd | v4.2: storyline steps you do instead of pay for: jobs (`work_go`), making the four baits (`MIX`), the boat's light, the newt. Extends world_year; world.gd extends this | 114 |
| world.gd | test layer ONLY: extends world_fen (then world_town, world_hart, world_wild, world_temple, world_pass, world_edit, world_ear, world_shed, world_waste, world_dig, world_works, world_reach, world_end, world_quay, world_folk, world_cove, world_wood, world_valley, world_land, world_core). `_setup_shot()` presets (--shot=name) and `run_tests()` (--selftest, ~2100 checks in one function; use unique local names). The scene attaches this file. | 2232 |
| g.gd | autoload G: save state `G.s`, all data tables (crops, fish, dishes, pets, villagers, heart events, achievements), economy rules | 2761 |
| combat.gd | combat scene (Descent floors, bosses) + its own --selftest | 2442 |
| cardlib.gd | v1.2, autoload "Cl": card data, what you own (G.s.cg), where each card comes from (`_home` lists per villager, `FEATS` for the 50 legendaries, `hint`), packs, guardian/vow cards, tags, strength, decks (`deck_for`, `toggle`, `build` quick decks, `readout`, `advice`). | 330 |
| card_ui.gd | v1.2, base for the two card scenes: colours, words, `_draw_card` (framed since v1.3: `cards/frame_<faction>.png`) / `_draw_sprite` / `_card_words`, `soft()` (a mipmapped copy for paintings, frames and gear), `_cover`, `_backdrop(faction, dim)` (`cards/bg_<faction>.png`), `_glow`, and the `hot` list with focus kept by name (`hkey`, `focus_on`, `sync_focus`, `move_focus`, `nav_tick`). | 330 |
| cards.gd | the card table: Summonforge played natively against a villager. Rules (op lists in `run_op`), villager AI (`ops_value`), `forecast` (what an attack will do), `why_not`, `aim` (pointer to the best target), forfeit, end screen, drawing. Entry: npc_menu -> world_core `card_table(id, night)`. Dev: `--shot=pick/open/board/hand/attack/aim/unit/hit/ask/done/rival`, `--powersim`, `--cardsim=<games> --simseed= --simout=` (per-card win rates), `--padplay` (a whole game through real pad events). | 1950 |
| cardbook.gd | v1.2, the card book: grid, filters, sorts, missing-card hints, deck building, pack opening. Entry: world_core `card_book(pack)` or the table's Card book button (then it goes back there). `--shot=book/miss/leg/burrow/pack/packs`. | 330 |
| cardroad.gd | v1.4, the solo card modes: Champions (eight bosses) and The Long Road (run mode). Drawing and input only; the rules are `champ_*`, `mast_*` and `road_*` in cardlib.gd and the `boon_*` hooks in cards.gd. Entry: the "Play" button in the card book. Games run in cards.tscn with `G.card_duel = {"champ": i, "hard": b}` or `{"road": 1}` and come back here. `--shot=champ/champall/new/map/card/relic/camp/event/train`, `--padplay` walks a road on the A button. | 330 |
| hub.gd | title screen, options, in-game updater (`check_update`, `_on_fetched`, `install_packed`; zip fallback `start_zip`) + its own --selftest | 830 |
| upd.gd | v1.6: fetches an update: file list from the GitHub API, git fingerprints, only what changed; `install_exe` builds, tries and swaps the packed Deck build | 240 |
| art.gd | autoload Art: atlas lookups, Art.piece/person/panel/button | 542 |
| save.gd | autoload Save | 93 |
| inp.gd | autoload Inp (keyboard/pad) | 292 |
| mus.gd | autoload Mus | 83 |
| sfx.gd | autoload Sfx: `play(id)` picks a take (`chop_1..3`), `soon`, `beds({loop: db})` | 120 |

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
- HUD / hotbar (v0.54): `draw_quickbar` calls `Art.hotbar` (art.gd: `HB_PITCH`, `HB_CELL`, `HB_X0`, `hotbar_slot_at`, `pack_cell`, row pips). Input: `hb_step`, `hb_pick`, `hb_row`, `hb_slot_of` in world_core.
- Backpack (v0.54, g.gd "backpack" module after `inv_take`): `G.s.pack` is 40 slots of `{id, n}` with namespaced ids (`t:` tool, `w:` weapon, `s:` seeds, `c:` crops/items). `s.seeds` / `s.crops` stay the totals everything reads; `pack_sync()` (called each play frame) keeps the slots in step and spills overflow into `G.spill`, which `drops_tick` turns into ground drops at your feet. `pack_gain`, `pack_room`, `pack_fits`, `pack_place`, `pack_pick`/`pack_put`/`pack_put_one`/`pack_take_one`/`pack_return_held`/`pack_trash`, `pack_sort` (`pack_group`, `SORT_TOOLS`), `pack_buy_row` (Marta's 4th row), `hb_*`, `weapon_now`. Shops call `bag_ok()` (world_core) before taking gold. `G.pack_unbounded` is on for the old selftests; `backpack_tests()` and the year sims run bounded.
- Inventory screen: `draw_bag`, `open_inventory`, `inv_*` (INV_X0/INV_Y0/INV_P, trash 40, sort 41), bag branch of `panel_tick`.
- Chest (v0.54): slots too. `G.chest_used`, `G.chest_room`, `G.chest_put`/`chest_get`/`chest_quick_stack`; `chest_cap()` is slots.
- Bow in the wilds: `wild_shoot`, `wild_arrows_tick`, `draw_arrows`, `w_arrows` (X fires when `G.weapon_now() == "bow"`).
- Eating in fights (v0.54.1, combat.gd): `food_in_hand`, `food_heal`, `try_eat` (`EAT_GAP`, `EAT_LOCK`, `eat_cd`); A calls `mine_pick`/`mine_interact` first in the mine. Item pictures: `G.item_icon` (dishes via `DISH_ICON` or main ingredient + plate flag, `PRODUCT_ICON`, machine goods via their input, quality via the plain id); `art/food_icons.png` (`na_*`, Ninja Adventure CC0 + a drawn cheese); `icon_tests()` in world.gd.
- Placement (v0.54): `keep_*` / `tree_blocked` (world_core, above `draw_tree`) hide any tree whose trunk lands in a structure's base. Structures register from the `ds` queue each frame (`keep_scan`), plus cart stops, the board and the temple ruins. `placement_tests()` in world.gd guards cart stops, prop overlaps and button clashes. The sweep audit: `--shot=atlasb --audit` writes `res://audit_atlasb.json` (each record tagged with its sweep tile) for an offline overlap check.
- Game data / balance: g.gd (`G.SEASON_DAYS`, `CROPS`, `FISH`, `DISHES`, `PET_*`, `HEART_EVENTS`, `BDAYS`).
- Updater: upd.gd (`start`, `line`, `pct`, `make_pack`, `make_exe`, `install_exe`) and hub.gd (`_on_fetched`, `install_packed`, `upd_applied`, `start_zip` when there's no file list, `upd_report`).
- A new screenshot preset: `_setup_shot()` in world.gd (add a `"name":` arm). Start it with `G.fresh()`: the selftest leaves its last save on disk.
- A new storyline: add it to `St.STORIES` + `St.ORDER`; hook its counters with `St.bump("key")` where the thing happens; tests in world.gd `test_valley()`.
- A collection screen (bag, a Journal book, the market stall): the paged grid in world_core (grep `the paged grid`): cells `{n, c, icon, dim, pad, lines}`, `pg_step`/`pg_jump`/`pg_settle` for the d-pad and LT/RT (actions `pg_prev`/`pg_next`, checked before block/attack in `panel_tick`), `pg_draw` for the page + detail box + counter. Journal sections: `JOURNAL_SUBS` in core, drawn and driven by `vx_draw_journal`/`vx_journal_input` in world_valley.gd; books come from `journal_book_cells()`.
- Stone and ore (v0.45): g.gd section "stone (v0.45)" and the ore curve above it (`ORE_CURVE`, `ore_value`, `bar_value`, `ore_mark`). Anything that's built: pay with `G.pay_place(info)` / `G.stone_take(n)`, show the price with `G.place_cost_text(info)`. Morning helpers: `paddock_feed_all`, `silo_dawn_feed` (called in `new_day`); the trough itself is `PADDOCK_TROUGH` in world_valley.gd.
- A new scene or place heart event: one entry in `Sc.SCENES` (scenes.gd); dynamic ones get a `make_*` function. Screenshot presets for scenes start `sc_` (other presets suppress scenes).
- The dog (v0.46): `G.dog()`, `dog_herds()` (whistle on the pause menu, graze until 5pm), `dog_collects()` (love 17+: `dog_collect` at dawn fills `G.basket()`, taken at `DOG_BASKET` in world_valley.gd).
- The market stall and Wren's herbarium (v0.47): g.gd section "the daily stall and Wren's herbarium" (`stall_keeper`, `stall_wants`, `stall_sell`, `stall_seeds`, `stall_buy_animal`; `HERB_SETS`, `herb_press`). World side: `STALL_POS`, `stall_menu`, `herb_menu`, `vx_npc_away` (keeper isn't roaming while minding the stall), `vx_npc_items`/`vx_npc_pick` (extra villager menu options).
- The winter half and the Valley Record (v0.48): g.gd section "the winter half and the Valley Record" (`WINTER_STONE` 1.5x quarry stone in winter, `WINTER_BUILD`/`build_stone` 3/4 stone price for buildings, carts and camps in winter; `stud`/`stud_mark`/`stud_blue` Bree's stud book; `fish_caught`; `valley_parts`/`valley_pct` nine weighted parts summing to 100). `scenes.gd` `valley_feast` (`make_feast`, only at 100%) and the winter `make_checkup` variant. World side: `draw_journal_valley` (record bars + "This season"), the stud book and full Fenn's catalogue in `journal_book_cells`, the frozen pasture pond (`winter_pond`, ice hole fishing). Hub title shows the record %.
- Fish round (v0.49): g.gd section "the catch log, the legendaries and the fish pond" (`FISH_CM` sizes, `LOG_ORDER`, `fish_size`, `catch_note`/`catch_rec` -> `s.catch`, flag `catch_log_full`; `LEGENDS` four legendaries in `FISH` with `leg: true`, never rolled (`fish_ok`), `leg_bite`/`leg_landed`/`leg_sight_now`, `BAIT`, trophies `trophy_<id>`; fish pond `fpond_*` in `s.fpond`, `FARM_BUILDS.fishpond`, roe `roe_<sp>` aged by the jar via `machine_out`). stories.gd: `leg_dawn`/`leg_lion`/`leg_queen`/`leg_frost` (new story fields `se` season, `need` flag, bring-stage `give`). scenes.gd: `tolly_log` (gives `tolly_lure`, bite wait x`LURE_BITE`). World: `BUILD` fishpond entry is `flat` (sorts first, whole rect solid); world_valley `fpond_menu`, `KOI_OF`, sightings (`sight`, `sight_tick`, `SIGHT_LINES`, `draw_sight`), trophies on the house wall, Tolly's catch log book. Art: `art/fish_icons.png` (`f_i_<species>`, `f_i_roe`, `f_i_aroe`, built from the fish packs) and `art/koi.png` (`Art.koi`, swimming sprites).
- Phase 5 (v0.50): g.gd section "Pip's guild vault and Wick's hot spring" (`VAULT_WORKS` floor/roof/door, `vault_build`, `vault_next`, `vault_restoring`, `VAULT_CHEST` added in `chest_cap`; `trial_ready`/`trial_land`/`trial_won`, `fight.trial` paid in `finish_fight`; `hs_open`/`hs_bottle`/`hs_soak`/`hs_water`, item `spring_water`). stories.gd `vault` (need `pip_vault_rumour`; flag, visit, live count, talk) and `spring` (bring stages now take `stone`). World: room `vault` in world_valley (`VT_*`, `vault_way` adds a choice to the Colossus lair menu, `vault_pieces`, `vault_targets`, `draw_vault_back`, `vault_trial`); the hot spring is core-side in the Glade (`HS_POS`, `draw_hot_spring`, `gl:hot`, blocked in `room_blocked`), spring water given in `animal_act`.
- The valley's land shape (v0.51): world_land.gd. Anything that's water, a path, a grove, a prop placed for looks, or the Cinder Stair floor lives there as data. New water must be added to `in_water` (blocking) and `lx_tree_ok`; new lanes go in a `*_LANES` list. Dev views: `--shot=atlasb` renders the whole overworld in 18 tiles (stitch them; see the changelog), `--shot=at_X_Y[_w|_e|_a]` stands you at (X, Y) on a mid-game save (winter, evening, autumn).
- Fenn's observatory (v0.52): g.gd section "Fenn's observatory" (`CONSTELLATIONS` one per season with points/lines on the 1280x640 sky, `stargaze`, `stars_seen`, `night_now`; counted in Fenn's catalogue and the Valley Record). stories.gd `obs` (need `obs_seen`, set at the locked door). world_valley.gd: room `observatory` (`OB_SCOPE`, `OB_CHART`, `obs_targets`, `draw_obs_back`) and the full-screen `stars` panel (`vx_draw_panel`, core stub). Art: `art/night_sky.png` (credited in credits.txt), `art/star_icons.png` (`st_<id>`), `art/obs.png` (`ob_*`).
- The feel pass (v0.53): shared pieces in art.gd (`heart`/`heart_pts`, `hearts`, `otext` outlined floating text, `vignette` red edge wash, `shadow` oval, `TIER_N`/`TIER_COL` tool tiers, `CAT_COL` item kinds, `mon_foot` measures each monster sheet's empty rows so sprites stand on their feet). Wilds combat in world_core (section "free-roam combat in the wilds"): `wild_swing` 3-hit combo (`w_combo`, `w_combo_t`, finisher 2x), attack buffer `w_buf`, hit-stop `w_stop` (checked at the top of `play_tick`), player knockback `w_kb`, `w_hurt_fx`, `w_regen` (hearts come back outside the wilds), `W_WIND` tell, floating numbers `pop`/`pops`/`draw_pops` (drawn in `draw_hud`). Tools: `tool_impact` per-tool particles/rings/shake (fired from `act_tick` on the target), `ACT_TOOL` + `qb_flash_*` (the slot of the tool that acted lights), `tool_named`/`seed_named` (name rises over your head), `tool_tier`, `tool_mod` (iridium = gold art washed violet), `plot_need` (red cross cursor + "needs the X" label). Hotbar: see the v0.54 line above (the radial menu and the v0.53 tools strip are gone). Item kinds: `item_cat`, `CAT_ORDER`. Menus: `menu_cols`/`menu_rows`/`menu_rect`/`menu_panel` (two columns past 10 entries). combat.gd: `atk_buf` + `buf_fire`, `hurt_fx`, `lost_i`/`lost_t`, damage numbers in `hurt_enemy`, "ring" fx, enemies y-sorted round the hero in `_draw`. UI screenshot presets: `ui_fight`, `ui_tool`, `ui_wrong`, `ui_bag`, `ui_pause`, `ui_tut`, `ui_bow` (a fixed 1/60 s clock so the frame shows what was set up).
- A new place: ROOMS + ROOM_MUSIC entries in core, then targets/interact/draw in world_valley.gd (`vx_room_target`, `vx_interact`, `vx_draw_back`, `vx_room_ds`).
- Valley rules for the new places (ledger, grazing, show, quarry, seam, stray): g.gd section "beyond the hedge (v0.44)".

## Dev measuring tools (v0.55)
- `--measure` (world.tscn, headless): every zone's size in 32px tiles, walkable tiles, tillable plots, real walking routes (16px flood over `blocked()`) timed at `SPEED`, the walk-in rooms, collider counts and `blocked()` cost. `run_measure` in world.gd.
- `--perf` (world.tscn, needs a renderer: `xvfb-run ... --rendering-driver opengl3`): sweeps the camera through 12 places on a mid-game save and prints draw-script ms, process ms, draw calls, primitives and sprites per frame. `--perfzone=<text>` limits it. `_perf_setup`/`_perf_step` in world.gd; core wraps `_draw`/`_process` (`perf_on`, `perf_draw_us`), `Art.n_draw` counts sprite draws.
- Phase 8 plan and the numbers: the Claude Doc "Summonforge map scale and performance plan".

## Ground chunks (v0.55): how the overworld is drawn now
- Still ground (turf, roads, paving, riverbanks, cliffs, cinder floor, temple flags, tufts, the mountain range, forest floors and walls, harbour ground) is drawn once per 512px square into a SubViewport texture; `draw_world` draws those textures (`draw_chunks`) and then only the moving and y-sorted things. Section "ground chunks" in world_core: `chunk_tick` (in `_process_all`), `draw_chunk`, `chunk_dirty_at(rect)`, `chunk_rev`, `ground_sig()`.
- Ground draw functions draw through `cv` (the world, or the chunk being drawn) - never `self` - and split still from moving with `if gs():` (still part) / `if chunk_pass: return` or `gd()` (moving part). A new still thing on the ground goes in one of the functions `draw_chunk` calls, through `cv`, behind `gs()`; if it depends on save state, bump `chunk_rev` or call `chunk_dirty_at` when that state changes.
- `--nochunk` draws the old way; compare `--shot=at_X_Y` with and without it (only animated things should differ).
- `ysort(ds)` is the depth sort (packed native sort, stable). Forest trees are cached per forest in `_ftree_cache` (`forest_trees_in`).
- Frame cap: `Save.fps_cap()` / `cycle_fps()` (60 / 40 / 30), in both Options menus.
- Plot keys "x,y" are parsed once each (`pk_xy`); `plot_ground_ok` is cached (`_pgo_cache`, cleared when decor, roads or flags change) because the hoe preview asks it 49 times a frame.

## The Descent's explorable floors (v0.58, combat.gd)
- Non-boss Descent floors (`deep`) are 52x30 tiles: `gen_descent` picks one of `DEEP_KINDS` by floor (halls / great hall / gauntlet / ring); `deep_fill` lays crates (`crates`, broken by `hit_crate` from `do_swing`/`do_spin`, solid in `prop_hit`), ore veins (rocks with `ore: true`, capped per day by `vein_ore` / `VEIN_CAP`, then stone), a chest, a mushroom, a gold chest in a pocket or the Ring's vault; `gates` hold the Ring's barred passage and its lever (`open_gate`). `deep_populate` spreads `fight_plan()` foes through the rooms (far ones doze). When the last falls, `next_wave` sets `floor_clear` instead of ending the fight; the stairs (`mine_pick`/`mine_interact` "stairs") then end it. `cave()` = mine or deep: both get lantern fog, the minimap and A-to-use. HUD: `draw_deep_hud` (layout name, open-stairs arrow). Dev: `--deepshot=N`, `--deepshot=N_clear`, `--deepshot=N_map` (writes layout_N.png).
- Boss floors (every 5th) and the Lands keep their fixed arenas.

## The v0.57 map (village 100x52, Brookside 48x52) - everything below the old town wall is out of date, see v3.1
- World 5440 x 4780 px. Village x 76..3275, y 1904..3576 (town wall at 3576). The river runs about x 3282..3462; Brookside is BROOKSIDE (3462, 1904, 1536, 1672). Below the wall: Cinder Stair from CINDER_Y0 3610, Gate Court, lava lake to ~4660; HB_X0 3232 east of which is the Harbour Road and Lantern Quay (shore ~4280, sea ~4476). Woods: east of Brookside (x 5000+, solid), east of the temple (solid).
- The village layout lives in a few named places in world_core: `BUILD` (Trade Row, Pond Green, Hall Green, North Lane, Garden Lane), `WELL`, `SQUARE` (paved whole by lx_roads), `POND`, `FOUNTAINS`, `BOARD`, `MUSEUM_DOOR`, `FEST_POS`, `VIL_GARDENS`, `ROOM_DOORS`, `NODES`/`EDGES` (these ARE the village roads: build_roads lays a road along every edge; `lx_main_edge` picks the wide ones; `main` in lx_roads the paved ones), and the village lamps at the top of `PROPS`. world_valley: `STALL_POS`, `SEEDHOUSE_DOOR`. g.gd: `NPCS` home/day/eve spots, `CART_STOPS`.
- Tolly's shack (v0.58): `SHACK` in world_land, `shack_board()` (lx:shack), nodes `sk`/`skb`/`shack`; Tolly's routine starts there.
- `map57(v)` (world_core) and tools/warp_v057.py carry a v0.56 position to v0.57: south of the wall +736 down (and +992 east past x 2240); river +992 east; Brookside stretched (x 3462 + (x-2470)*1.536); the village's east half stretched x1.887 about the spine at x 1180, all of it stretched x1.786 down. Every hand-placed village thing was then set by hand.

## The v0.56 map (88x48-tile farm) - the farm's east end and the temple are out of date, see v3.0
- The world is 4448 x 4044 px (W, H). The farm runs x 0..2824 (TWALL), y 300..1834 (BAND_Y0). The Lost Temple is TEMPLE (2888, 300, 1560, 990), with a wood under it (solid) down to the band. The band is 1834..1904; everything south of it (village, Brookside, Cinder Stair, harbour) is the v0.55 layout moved down 544 px. East of Brookside (x 3470+) is a solid wood kept for Tidal Cove.
- `old_map(v)` in world_core turns a v0.55 position into today's (y >= 1265: +544; else x >= 1880: +928). `tools/warp_v056.py` is the script that moved every Vector2/Rect2 literal; run it (with --dry first) over anything written against the old map, such as the village re-layout in `git stash@{0}`. Screen and room coordinates are never touched by it (they sit inside the farm's corner, which did not move); the pass room (PASS_PTS, PASS_H) is the one tall room and was put back by hand.
- New farm ground (world_land.gd): the east and south fields, `EAST_POND` (fishable, in `duck_d`), the south field lane and the east cart track in `FARM_LANES`, the south-east wood, the copse under the mountain and the wild fruit orchard in `GROVES`. Tillable: about 800 plots (`--measure`); `plot_ground_ok` keeps an 80 px headland along the hedge and the east wood.
- Dev map: `--shot=atlasb` sweeps the whole overworld screen by screen (`--atlasbox=x,y,w,h` for one part); stitch with `tools/stitch_atlas.py` or `tools/stitch_box.py`. Each screen draws the side of the wall its centre is on.

## Test and ship loop
```
GD=/home/claude/tools/Godot_v4.3-stable_linux.x86_64   # from /home/claude/summonforge-descent/project
timeout 170 $GD --headless --path . res://world.tscn --quit-after 60 -- --selftest   # 2130 PASS / 0 FAIL at v1.6.0 (prints a BALANCE line: farming year, quarry year, full-play year)
timeout 120 $GD --headless --path . res://combat.tscn --quit-after 60 -- --selftest  # 184/0 at v1.6.0
timeout 120 $GD --headless --path . res://hub.tscn --quit-after 30 -- --selftest     # 154/0 at v1.6.0
timeout 170 $GD --headless --path . res://cards.tscn --quit-after 20000 -- --selftest # 169/0 at v1.6.0 (card table, book, decks, sources, pictures; ~1 min)
```
Count with `grep -c '^PASS'` / `'^FAIL'`. Screenshot: `xvfb-run -a -s "-screen 0 1280x720x24" $GD --rendering-driver opengl3 --path . res://world.tscn -- --shot=<name>`. Delete shot_*.png and .godot before zipping.

## Steam Deck export (v0.53.1)
`build_steamdeck.sh` (repo root) stages project/ into build/stage, writes a `importer="keep"` .import beside every PNG/OGG/font (the game reads them raw with Image/AudioStreamOggVorbis.load_from_file, which only works if they're packed as-is), imports, then `--export-release "Linux"` with project/export_presets.cfg (embed_pck, include *.json/*.txt). Output build/steamdeck/SummonforgeDescent.x86_64. The project folder never gets .import files. Exported-build behaviour: `Save.default_fullscreen()` (template feature or SteamDeck=1), `hub.gd` `upd_target()`/`exported_build()` use the executable's folder and the updater stages but never copies. The exported binary runs every selftest: `./SummonforgeDescent.x86_64 --headless res://world.tscn --quit-after 60 -- --selftest`. `deploy_steamdeck.sh` = scp/rsync to deck@steamdeck:~/Games/SummonforgeDescent + steamos-add-to-steam. Templates: ~/.local/share/godot/export_templates/4.3.stable/.

## GDScript gotchas that have cost time
Lambdas capture by value (use plain locals). No `a ? b : c`. `draw_circle(pos, r, col)` only. "Already declared in this scope" in run_tests: use unique names. JSON reload turns ints into floats. core cannot call functions defined in world.gd except via `call("name")`; for world_valley.gd it uses the `vx_*` stubs instead.

## Keeping the card table in step with the web card game (Jon's standing rule)
Whenever the web Summonforge artifact changes (cards, art, rules), mirror it into Descent in the same job:
1. Pull the live web build: Artifact read (index.html + art*.css) into /tmp/claude-0/sf/pub, extract images to /tmp/claude-0/sf/img (one file per first selector; export_cards.py maps multi-selector aliases).
2. Run tools/cardart/export_cards.py. It rewrites project/art/cards (cards.json + pictures). It translates each rare+ card's arrive/fall/cast JS into op lists via RULES and STOPS on anything untranslated: add a RULES entry (and the op in cards.gd run_op + ops_value + the selftest's known list) rather than skipping it.
3. Rules changes (keywords, turn flow, powers) go into cards.gd by hand; check the web code for the same function names (dealUnit, combat, startTurn, POWERS, pw_* cards).
4. Run the cards selftest + a --shot=board, bump G.VERSION, ship.
5. Balance, both ways round, because the two AIs play differently:
   - Descent: `--powersim` (1000 mirror games per hero power; all 28 were 53-63% at v1.2) and `--cardsim=20000 --simseed=1 --simout=/tmp/a.json` (about 2.5 min; run two at once).
   - Web: `node tools/cardart/web_sim.js 86400 <index.html>` plays the web build's own engine and rival in about a minute, Valley, Sets and Terrain included.
   - `tools/cardart/strength.py a.json b.json` turns the first into strength.json (1-10 per card), used by both deck builders.
6. Hands off the live page by hand: edit a script. `rebalance.py` (v81 -> card numbers) then `web_v82.py` (screens) made v82; `web_v83.py` (art, names, screens) made v83 from it. Next time start from the LIVE page and write a new pair; these two are the record of what changed.
8. Pictures (v1.3 / web v83): `tools/cardart/scenes.py` + `scene_list.py` paint every spell, terrain and trap (one short function per card: a backdrop, creatures from the card sheets, effects); `units_v83.py` builds unit sheets from single characters; `paint_v83.py` does the full-art fixes; `backdrops.py` the wide table backdrops. They write to /home/claude/art_out, which `web_v83.py` and `export_cards.py` both read, so the two versions can't drift. The packs come from Jon's uploads (sources in project/credits.txt).
7. `export_cards.py --data` writes cards.json only and leaves the pictures alone. The starter cards' effects are hand-written in its FX table: change them there too.
Not ported yet (export skips them): Terrain (tr_*) and Set traps (set_*), the Valley faction, hero portraits, packs/crafting/quests.

## Pads and the Deck's desktop layout (v0.58.2, inp.gd)
- Pad bindings use `ANY_PAD` (-1): a fresh InputEventJoypad* is for pad 0 only, and a Deck can hand over its controls as pad 1+.
- On Steam's DESKTOP button layout X means "show keyboard". Steam keeps the press, so the game never hears X. `note_input` spots a Deck that sends desktop keys and no pad, and raises `warn_up` (`_draw_warn`) once per launch; world and combat wait behind it.
- Options > Controller check: `toggle_check`, `check_lines`, `_draw_check`, in both Options menus.
- combat.gd `_notification`: a fight pauses when the window loses focus.

## Delvers' Landing, the lift, auto-descend (v0.59)
- Place: world_land.gd `LANDING_FIRE`, `CAMP_STASH`, `DEPTH_BOARD`, `LIFT` (bottom-centre of the shaft), `WARN_SIGNS`; `draw_lift_shaft`, `cinder_steps` (still, in chunks), `cinder_dark` (after the world), `lift_running()`, `lift_menu()`. Art: `art/cl_lift.png` + rects in cl_mine.png (`lift_*`, `warn_plate`, `lan_on/off`).
- Stops: `G.lift_stops()` from `descent_best`. Daily pickings: `G.descent_mark` / `descent_picked` (`s.picked_day`, `s.picked`).
- Pay: `G.finish_fight` descent branch pays `fight.gold`, `fight.items` and ore. Chest ore in the Descent goes through `vein_ore` (12 a day).
- Auto-descend: `Save.auto_descend()`, combat.gd `auto_on`, `ad_t`, `ad_tick`, `go_down`. Pause rows: `pause_opts()` (id based).
- Dev: `--shot=at_X_Y --lift` shows the lift running.

## Lava (v0.59.1)
- Baked by `tools/bake_lava.py` (numpy, Pillow) into `art/lava_lake.png`, `art/lava_streams.png` and `art/lava.json`; drawn by `draw_lava` in world_land.gd. `lava_solid()` and `lava_pools()` read the collision points from the json. To move a stream, edit `STREAMS` and re-bake.

## Moving between places (v0.60)
- Never set `room` or `P.pos` directly from an interaction. Write the swap as a `..._now()` function and call `travel(swap, kind)`; for another scene, `Tr.scene(path, kind)`. Kinds: fade, iris, left/right/up/down. `ROOM_WIPE` picks the kind per room.
- `Tr.instant` is on for tests, soaks and screenshots: the swap happens inside the call.
- Anything that reads input or ticks must stop on `Tr.busy()`. Focus loss calls `Tr.finish()` before pausing.
- `door_out(r)` / `door_face(r)` are the ONE table of where a place lets you out. Valley rooms: `vx_door_out`. Do not put positions in `vx_leave`.
- `room_via`: set when you enter a room from Thornwood, so leaving takes you back to the same trail.
- Fights and card games: set `G.ret = here()` before the scene change; `come_back()` restores it. `G.fight_result.lost` sends you to the Healer's door.
- `--doors` prints the audit (`DOOR|` and `LOCK|` rows). Add a row to `door_rows`, `more_door_rows`, `link_rows`, `return_rows` or `run_locks` with every new way in or out: the selftest runs them all.

## Friends' homes and Thornwood (v0.60)
- Rules in g.gd: `HOMES` (hearts, keepsake, `fx`, daily), `home_open`, `home_keepsake`, `home_daily`, `home_stat` (feeds `pstat`), `home_mail`. A new friend needs `HOMES`, `HOME_AT`, `HOME_DOORS`, `HOME_ROOMS`, `ROOMS["hm_x"]` and `ROOM_MUSIC`.
- Shops after hours: `shop_key` (5 hearts, not on a rest day).
- Thornwood is room "thorn" with its own coordinates (`TH` 1536 x 1664) and camera (`vx_cam`). Open ground is `TH_AREAS` + `TH_WAYS` (`th_d` = distance outside it); paths are `TH_PATHS`, laid in `zone_dirt` and drawn with the valley's earth tiles while `zone_on`. Since v2.9.1 the ground is a picture for each season, `python3 -I tools/bake_thorn.py project/art` -> thorn_ground.png, `_a`, `_w` (its shapes = `TH_*`), pool and paths included; `th_make_flat` lays the tufts and ferns on it. Trees: `th_make_trees`, kept back from walkable ground.
- Flags: `thorn_open` (brambles), `thorn_cut` (south track), `thorn_chest`, `thorn_p0..3`, `thorn_book`; `s.oak_week`.
- Dev: `--shot=in_ROOM-X_Y[_e|_n|_w|_a] [--open]`; `--perfzone=thornwood`.

## Tidal Cove (v0.61)
- Room "cove" (1792 x 1024) is in `ZONES` (world_core) with "thorn": rooms with their own coordinates, `vx_cam`, `vx_blocked` and `vx_draw_zone`. A new zone goes in that list.
- The tide: `G.tide_out()` 0..1 by the clock (out 6 to 11 and 17 to 22), `tide_low`, `tide_no` (which low water, for daily limits), `tide_text`. The water's edge is `cove_sea(x)`, between `sea_hi` and `sea_lo`; collision, targets, gather spots (`vx_node_ok`) and drawing all read it. `cove_tick` walks you up the beach ahead of it or carries you to `CV_SAFE`.
- Art: `tools/bake_cove.py` bakes `art/cove_ground.png` (the whole still ground) and `art/cove.png`, and writes the `cv_*` rects into atlas.json. Its `shore_hi` and `POOLS` must match `sea_hi` and `CV_POOLS`.
- Fish with `"tide": true` are only ever rolled by `G.fish_roll_tide`; forage with `"beach": true` never spawns on the farm, in the Glade or in the stall's wants.
- State: `s.shells`, `s.rpool`, `s.wreck_week`; flags `cove_seen`, `cove_boat`, `cave_float`, `shell_full`, `wreck_seen`. Discovery letters: `G.place_mail`.
- Dev: `--shot=in_cove-X_Y --at=9 [--boat]`; `--perfzone=tidal`.

## The living village (v0.62)
- A villager is in exactly one place: `npc_at(id)` is "work", "home", "stall" or "out". Rooms ask `room_staffed(room)`, cottages `host_in(id)`, the street `npc_here(id)`. Never draw or target a person without asking one of these.
- Where they mean to be: `npc_goal_at(id, t)`: bed > fair > weather > birthday > gathering > day off > `ROUTINE`. `WORK[id]` is the node where they go indoors; `npc_home(id)` is their front door.
- `NODES` are places. `EDGES` are drawn roads (build_roads lays one per edge); `WALKS` are ways to walk that aren't roads. The selftest walks both. `node_names` finds the shortest way. `npc_stand` gives each of them their own spot round a node.
- Out when you call: `person_target` offers `note:<id>` instead of `npc:<id>`, and `npc_menu(id, true)` keeps only `NOTE_ITEMS`.
- Talk: the chapter lines in `G.TALK` once per chapter (`s.tk_ch`), then `Fk.talk`, which picks by tag and never repeats until it must (`s.heard`). To add lines, add to `Fk.LINES`; the tags are listed at the top of folk.gd.
- Gatherings: `Fk.GATHER` by `day % 7`. Joining sets `s.gather_day`; the river one sets `s.river_day` (read in `start_fish`).
- Sheets: `tools/bake_dani.py` builds Dani on the villagers' body from `hl_F100`; `tools/bake_folk.py` gives Fenn, Bree, Odo, Wren and Pip their own hats. Dani's old large art is kept in `tools/art_src/`.
- In tests, `enter_room` puts everyone where the clock says; call `npc_init()` after setting the time by hand.
- Dev: `--shot=fk_DAY_HHMM_X_Y`. The selftest prints `BALANCE village` (how many are out of doors, a whole week walked).

## Lantern Quay (v1.0)
- The land is in world_land.gd ("the Harbour Road"): `QUAY_LAND`, `PROM` (paved, whole tiles), `quay_wall_blocks` / `quay_steps`, `PIER`, `JETTY`, `QUAY_*`. `harbour_walk(p)` is the one rule for where you can stand. `harbour_floor` lays the valley's own turf and earth, so seasons work there.
- `forest_hole` keeps trees off the quay; `forest_floor_hole` stops the forest floor further back, so the join is hidden under trunks.
- Art: `tools/bake_quay.py` (sand, lighthouse, boat, crane, nets, pots, wall).
- `G.QUAY_SWAPS`: fish for farm goods, never gold. Keep it that way: the selftest checks nothing swapped for sells for more.
- Odo's boat is storyline `seat` in stories.gd; its last step is `seat_scene`. Flag `lass_afloat`.

## The ending (v1.0)
- `chapter_check` moves to chapter 6 when the fourth guardian falls. `finale_ready()` holds until flag `ending`. It starts by the well after 18:00, or from Ashe's menu.
- Cutscene step "roll" is the credits: `{"t": "roll", "d": secs, "lines": [...], "path": [points to pan over]}`. Skipping any cutscene still calls `cs_on_done`.
- Shots: `--shot=end_0`, `end_2`, `end_9` (credits), `end_w` (wedding); `mn_market`, `mn_note`, `mn_light`, `mn_last`.

## Finding bugs (v1.0)
- `world.tscn -- --fuzz --seed=N --steps=N` walks up to everything in every place, picks at random from every menu, saves and reloads, and prints `FUZZ BAD` lines and script errors. About 9,000 steps in 15 s. seed % 4 picks how far on the save is. Run a few seeds before every release.
- `unstick()` runs after every `travel()` and every morning: nobody arrives inside furniture.

## The map (v1.0)
- `art/map.png` is a miniature of the real overworld. After any change to the land, run `GODOT=<engine> tools/bake_map.sh` from the repo root.

## v1.1: the ridge, the hollow and what comes after
- Zones: "ridge" 3072 x 1152, "hollow" 2112 x 1408, both in `ZONES`. Ground is baked by `tools/bake_reaches.py <ruined temple/Tiled_files> <glacial Layers> <Reef Content> project/art`; keep `HR_*` / `SH_LAND` in world_reach.gd in step with the shapes there.
- Gates: `G.ridge_open()` (quarry bridge + Gale circle), `G.hollow_open()` (Tide circle). Earned ways: flags `ridge_line` (goods line, Fenn's hill) and `hollow_stair` (Lost Temple). Leaving anywhere that isn't a plain front door: `reach_to(room, pos, face, wipe, by)`; `reach_by` says which way you came.
- Fish that belong to one water: `G.OWN_FISH` + `fs.own`; `G.NIGHT_FISH` only from 7pm to 5am. `tide: true` in FISH keeps them out of every other water.
- Seams: `G.lode_ready/lode_take(id, item)`, three days' rest. Skysilver and lampglass sell for almost nothing on purpose.
- Valley works: `G.WORKS` (share kinds crops, kcrop, kfish, item, stone, ore, floors, swaps), `work_begin/can/give/ready/finish`; done = flag `work_<id>`. `stat("floors")` counts Descent floors cleared, `stat("swaps")` fish market swaps.
- Vows: `G.s.vows`, `G.vow_on(v)` (Descent only), `vow_settle(fl)` from `finish_fight`. Marks, never gold.
- Small days: `G.EVENTS`, day `EV_DAY` of each season; places in `EV_AT`. The two games reuse the fair's timing bar with `fs.ev`.
- Hooks: `HOOKS` (12) in world_works.gd, flags `hook_<i>`. Pale ones: `G.pale_roll`. The pin: `G.s.pin` + `G.pin_rows()`, drawn by `draw_pin`.
- Words after the ending: Fk tags `after`, `ending`, `who_me|ashe|dani|all` (from `G.s.finale_who`). Dani has her own list in `Fk.LINES`, said by `talk_dani_work`. `Fk.CHAT_NEED` holds back overheard chats until something has happened.
- Dev: `--shot=in_ridge-X_Y`, `in_hollow-X_Y`, `in_pass-X_Y`, `in_skerry-X_Y`, `wk_board|work|vow|pin|people|wick|ev0..ev3`; `--flags=a,b,c` sets flags for `in_` and `at_` shots.
- A drawing loop that steps by a computed height must have a floor on the step (`maxf(1.0, ...)`): the waterfall once stepped by zero and ate all the memory.

## v1.2: the card game, end to end
- Card state is all in `G.s.cg`: own, new, decks {faction: ids} (no entry = auto), packs {faction or "tide": n}, pack_day/pack_n, guard_day, pw, w, l, f, quick.
- Sources: villager lists (`Cl._home`, two villagers a faction, split evenly), Marta's packs (`shop_packs`), Quay swaps of kind "cards", a guardian a day (`Cl.guardian_card`, in G.finish_fight), vow stone (`G.vow_card`), card night (G.card_duel.night), and `FEATS`: checked once a second in the world beside `ach_check`, and at the end of each game. A feat is just a test on state that's already kept, so nothing done earlier is lost.
- Cards stay out of `valley_parts` (the record), on purpose. Packs only ever cost gold; nothing about cards pays more than the old 60g a day per villager.
- The pointer: `hot` is rebuilt by every _draw, so focus is remembered by name ("hand:2", "slot:[0, 1]", "attack:<null>"), not by index. Move it with `focus_on(key)`.
- Shortcuts at the table only move the pointer. Keep it that way: a stray X must never attack.

## v1.4 / web v84: champions, The Long Road, mastery, moving legendaries, the Valley's own cast
- One data file for both games: `tools/cardart/modes.json` (always-on effects "boons", bosses, road numbers, encounters). `web_v84.py` bakes it into the page; `modes_export.py` writes `project/art/cards/modes.json` (`Cl.M`) without gold, Sets, Terrain or Valley, plus relics.png, ev_*.png and `live/*.webp`. Change a number there, then run both.
- Boons sit on a player (`p.boons`, counters in `p.bs`): the same ids and effects in `web_v84.js` (`boonTurn` ...) and cards.gd (`boon_turn` ...). A champion has one, a road deck has one per relic.
- Road state is `SAVE.run` on the web and `G.s.cg.run` here (st: map, fight, card, relic, camp, event, pick; `todo` holds what a stop still owes). `loop` on a player means the deck reshuffles instead of losing. A trained card is `<id>_p`, made on demand by `plus()`; it shows the base card's picture and never enters the collection.
- Rewards: web pays gold and packs; Descent pays packs and cards only, never gold, and stays out of the valley record.
- Hero levels: per hero on the web (`SAVE.hx`, second power `SAVE.hp2`, `myPower(f)`), per faction here (`cg.mx`, `Cl.mastery`). Duels carry the chosen power, so `DUEL_V` is 5.
- Moving legendaries: `live_v84.py` warps each painting into ten looping frames. Drawn by `_picture()` here and `.live>i` on the web (still in the collection grid until hovered, off with reduced motion).
- The Valley (web only) used another game's characters until v83. `valley_v84.py` builds the replacements; ids, costs, stats and rules are unchanged. Do not bring the old names or sprites back.
- Balance tools: `node tools/cardart/road_sim.js 150 1 <index.html>` (add `boss` for the champions) and `cards.tscn -- --roadsim=80`. A plain bot finishes a rank 1 road about 1 time in 5 on the web and 1 in 3 here.
- Web build order: live v83 page -> `valley_v84.py`, `scenes.py`, `live_v84.py` -> `web_v84.py <v83 dir> <art out> <art_in> <out>`.

## v1.5: the Old Quarry at full size, two weapons, the eighth stone, the title screen
- Zone "quarry" 2560 x 1536. Ground and sprites: `python3 -I tools/bake_quarry.py <Raven 32x32.png> <Reef Content> project/art` -> quarry_ground.png, quarry.png (`og_*`, `wi_spear`, `wi_hammer`; the `qy_*` prefix is Lantern Quay's). `LIP1/LIP2/STEPS/POOL` there = `OG_L1/OG_L2/OG_STEPS/OG_POOL` in world_dig.gd. What faces and the seam pay is unchanged, in g.gd.
- Ways in: `vx:quarry` (Brann's bridge) and `wd:tram` / `og:tram` (flag `quarry_tram`, `G.tram_mend`). `reach_by` says which, so `door_out` lets you out the same side.
- Bluestone: `G.lode_*`, ids qb0..3 and qbc, sells for 6g on purpose. The banker bench: `fs.ev == "wedge"`, `G.cut_finish(job, score)`; patterns are DECOR entries with `need` (hidden until cut: `G.decor_known`) and `stone` instead of `cost`. Use `can_place/pay_place/place_cost_text`, never `.cost` directly.
- Story "eighth": flags carver_open -> eighth_cut -> eighth_haul -> (a day) -> St.bump("eighth_night"). `eighth_up()` draws and blocks the stone. Reward: +1 stone a quarry face; the ring gives 30 energy a night.
- Weapons: `G.ARMS` holds reach, width, damage, rhythm for spear and hammer; `G.arm_hits` is the one hit test, used by combat.gd (`arm_strike`) and the wilds (`wild_arm_hit`). Held attacks (lunge, slam) are in the Descent only. `Art.blow` draws whichever weapon is moving. The combat selftest fights the same packs with all three and prints a BALANCE line: keep packs within 15% of the sword.
- Fishing: `start_fish` is overridden in world_dig.gd. `cast_water(p)` must know every water you can fish: add new ones there. `cast_at` is where the float is; `Art.rod_points(..., at)` runs the line to it. `test_cast` casts from every bank in all four directions.
- `come_back()` calls `vx_scene_enter` BEFORE it puts you back where you stood: a zone's scene_enter sets your position.
- Title screen: `python3 -I tools/bake_title.py <glacial Layers> <High Forest/Trees/Background.png> project/art [preview.png]` -> title_sky, title_cloud, title_land, title_logo, farmbin. Moving parts are in hub.gd `draw_scene`.
- hub.gd `click_at` returns after ONE press. A press can change the page, and with it every row's position, so never carry on down a list after `go()`. The selftest clicks every page from top to bottom.
- `Save.setting/set_setting` keep one ConfigFile in memory. Don't open settings.cfg anywhere else.
- Dev shots: `--shot=in_quarry-X_Y[_n]`, `in_carvers-X_Y`, `cast_u|d|l|r|river|quarry`, `arm_spear|hammer|wind|sword`; hub `--shot=main|options|...`.

## v1.6: the Amber Waste, whole pictures for the one-screen places, the boathouse, an updater that works on the Deck
- Zone "waste" 2816 x 1664. Ground and sprites: `python3 -I tools/bake_waste.py <TilesetDesert.png> <Reef Content> project/art` -> waste_ground.png, waste.png (`wa_*`, `f_i_*`). `SQUARE/OASIS/SUN/DIG/PATHS` in the tool match `AW_*` in world_waste.gd. The three people (`npc_sefa/idra/haddo.png`) are at the end of tools/bake_folk.py.
- Data in g.gd ("the Amber Waste"): `waste_open()` (Stone circle), `dig_brush`, `tiles_lay`, `stair_mend`, `blow_next/blow_finish`, `SALT_SWAPS`. State: `s.tiles`, `s.tiles_laid`, `s.tile_day`, `s.wdig`, `s.salt_day`, `s.well_day`, `s.dome_day`. Flags: waste_seen, sun_floor, noon_seen, noon_chest, glass_stair, blown_*, price_done, bh_open, tom_boat, tom_done.
- The heat: `heat_on()` (10am to 4pm, clear or rain, not after the well) and `ws_shade(p)`; one energy every 6 s in the open, never below 15. Soft sand: `in_soft(p)`, through `mount_mult()`.
- The gap in the wood for the Salt Road: `salt_gap(p)`, through `forest_hole` / `forest_floor_hole`.
- One-screen places: `python3 -I tools/bake_rooms.py project/art` -> room_<glade|orchard|pasture|fen>.png (`_w` for snow, not the fen), room_dome/noon/boathouse.png, shed.png (`bh_*`). `OUT_ROOMS` + `draw_out_room()` in world_core draw them right to the edges and give them the sky's colour at night. `FEN_POOLS` is solid and must match the tool. Run bake_waste before bake_rooms (it borrows `wa_rug`).
- update.json (repo root) is the list the updater reads. `tools/make_manifest.py` writes it, and build_steamdeck.sh runs that: build BEFORE the release commit so the list matches, or the updater falls back to GitHub's list (60 an hour per address) and then the zip.
- Updater test: `SummonforgeDescent.x86_64 --headless -- --updtest --updbase=http://127.0.0.1:PORT` against a server giving `/tree.json` (the GitHub trees reply) and `/raw/<repo>/<sha>/project/...`. Every build must answer `-- --bootok` with `BOOTOK <version>`: that's how an old build decides a new one is fit to replace it. Don't remove it.
- Packed builds made by the updater hold raw .gd/.tscn/project.godot, not the exporter's converted ones. Both run the same.
- Shots: `in_waste-X_Y`, `in_dome-X_Y`, ... with `EXTRA="--wx=2 --tiles=5 --hr=18 --story=price:6 --flags=a,b"`; hub `updating`, `updated`.

## v1.7: sound, the insides of the houses, the three shores
- Sounds: `python3 -I tools/bake_sfx.py <folder of the Ninja Adventure wavs> project/art/sfx`. Every kind has a target loudness at the top of the tool (`TOOL`, `HIT`, `STEP`, `SOFT`, `UI`, `AMB`), so change a level there, not in the `Sfx.play` call. A file called `x_1.ogg`, `x_2.ogg` ... is a take of `x`; code only ever says `x`.
- A tool's sound plays when the blow lands (`act_tick` -> `tool_sound`), with `edge_<tier>` over it for an improved tool. The swish at the start is `tool_windup`.
- `Sfx.beds` takes every loop that should be going at once; anything left out fades away. World: `place_beds` every 0.4 s. Fights: `fight_beds` in combat.gd. The title clears it. A new place needs a line in `ground_kind` and `place_beds` (world_ear.gd).
- The test "every sound effect file exists" reads every `Sfx.play("...")` in the code and looks for the file.
- Insides: `python3 -I tools/bake_inside.py project/art [room ...]` -> `in_<room>.png` (walls, floor, windows, mat; drawn at half size and doubled). `draw_inside(room)` in world_core draws one and darkens the glass at night, greys it in rain and whitens it in winter. `WINS` has the window places and MUST match the tool: the daylight on the floor uses it too. Furniture is still `room_pieces` / `HOME_ROOMS`; a fireplace or stove has its chimney painted at the same x.
- Shores: `python3 -I tools/bake_harbour.py project/art` -> room_harbour/isle/skerry.png and harbour.png (`hb_tower`, `hb_tower_on`, `hb_ferry`, `hb_ferry_rot`). `draw_sea_back` draws what moves (surf from `shore_pt`, glints, ferry, gulls), `draw_sea_front` the dusk and the lantern's light.
- v1.7.1: `Art.base_xf` is the caller's scroll. Anything in art.gd that turns or squashes the canvas builds on it and puts it back; never `draw_set_transform(Vector2.ZERO)` there. `hand_weapon` did, so in a scrolled dungeon the fog, foes and effects drawn after a swing all slid (seen on Jon's Deck). The combat selftest guards it; `--deepshot=N_swing` shows it.

## v1.8: certification, words, comfort, the farm editor
- **The release gate**: `GODOT=<engine> tools/certify.sh [project|deck|all] [steps]`. Four suites on the project and on the Deck build, 32 old saves on both, 16 soaks (6,000 steps each), memory. Ship only on CERTIFIED.
- Old saves: `tools/testsaves/v<version>_<fresh|early|mid|ending>.json`, made by each shipped build's own fuzzer. `--savecheck=<folder>` loads each, compares every value, goes in every room, sleeps three nights, saves and reloads. Add four from each new release.
- The year sims fail the suite if farming leaves 23,300 to 25,800 or full play leaves 57,500 to 60,500.
- Words: never call `draw_string` / `draw_multiline_string` outside the card scenes. Use `Art.ds(self, f, pos, text, align, width, size, colour)` and `Art.dms(...)`, and `Art.tw` to measure. They hold a minimum of 13, grow with Options > Reading and comfort, and never outgrow the width or the line count given. `--big` on any shot shows the large size.
- `Save.big_text()`, `shake_on()`, `calm()`; rows in `comfort_rows()`. New shakes go through `shake()`; new full-screen flashes must ask `Save.calm()`.
- Farm editor: `ed_why(at, kind)` and `bld_why(building, at)` in core are the only rules for what fits, and return the reason in words. A stroke calls `ed_begin()` before it changes anything. Shots: `editor` (`--area`, `--bld`), `editfarm`.
- Editor cursor: compare the mouse by its SCREEN position (`ed_aim`). Its world position changes whenever the camera moves, which made the cursor run away in every version before 1.8.

## v1.9: changing buttons (inp.gd, "change buttons")
- `Inp.open_binds()` opens the list anywhere (`rb == LIST`; the game waits on `rb >= 0`). One row per action, a pad column and a keyboard column. `bind(a, ev)` swaps, or returns "!<action>" when it would leave another job with nothing. `_mend()` puts any loaded file right. Rule: every action has exactly one pad button and none is shared (`binds_whole` in the tests).
- `_sync()` keeps `ui_cancel`, `ui_accept`, `pg_prev` and `pg_next` on the player's own Back, OK and row buttons. Never check a pad button by number in the game: use the action.
- Words: never write "LB" or "X" in a line. `Inp.pname("attack")` is the pad button's name, `Inp.say("Press {attack}")` fills it in, `Inp.glyph(a)` is the short one for the device in use.
- A held trigger only counts once: `_input` swallows the repeats.
- Shots: `binds`, `bindwait`, `bindmsg` (this one saves a change: delete user://binds_v4.json after), `layout`.

## v2.0: the Mountain Pass, and the card table up to web v88
- Pass: room "pass", 1600 x 1760, not in ZONES but it draws and blocks the same way. Ground: `python3 -I tools/bake_pass.py <glacial Layers> project/art` -> pass_ground.png, `_a` (autumn), `_w` (winter), pass.png (`mp_*`). `L1/L2/L3/STEPS/BECK/POOL` there = `MP_*` in world_pass.gd. What other code needs is in core: `PASS_IN`, `PASS_MINE`, `PASS_CAMP`, `PASS_GUILD`.
- Everything about the pass is in world_pass.gd; `vx_pass_interact` still carries the quarry bridge (world_valley) and the goat track (world_reach). `test_pass` walks to everything, times farm to mine (under 13 s) and checks nothing stands in a wall, the water or a doorway.
- Flags: `pass_hoist` (`G.hoist_mend`), `goat_0..3`, `goats_met`, `pass_ledge`, `pass_cache`; `s.goat_day`, `s.glass_n`.
- Card table: the block is `step_phase` (`step_options`, `step_pick` for the villager, `step_sel`/`step_done` for you, `BLOCKS` a game). `steps_on` is off in the older tests. `sure_win(s)` asks whether a blow lands whatever they block. The Rift: `rift_dmg`, from `RIFT_FROM`, off on the road and against champions.
- `Cl.cap_leg` is the one place that holds a deck to `MAX_LEG` legendaries.
- export_cards.py now reads the page's later blocks: `Object.assign(ART`, `TUNE` (its second list REPLACES a card's entry in the first) and the `dq_` cards. New pictures go in /tmp/claude-0/sf/new/<id>.png first. Check with `node tools/cardart/web_sim.js 72 <index.html>`, dumping its CARDS, against cards.json: every number should match.
- Not ported, because Descent has never had what they need: second banners (so Sigils, Forge and the six signposts), Set cards, Terrain, the Valley, duels.
- `--simskip=<prefix>` leaves a batch of cards out of `--cardsim`.
- Shots: `in_pass-X_Y[_a|_w|_n]`; cards `block`, `blocked`, `new`.


## v2.1: the foot of the pass, as the farm sees it
- `python3 -I tools/bake_foothill.py project/art` bakes foothill.png, `_a`, `_w` (800 x 330, laid at `FOOT_AT`), and also snow_edges.png (`n` + each road-edge piece: `ngT0`..) and snow_cliff.png (`ncfM0_*`..), writing those names into the atlas. No outside art needed.
- `draw_foothill` (into the ground chunks) and `draw_foothill_live` (the falls) in world_core.gd replaced `draw_mine_mouth`. `FOOT_PINES`, `FOOT_LAMPS`; the lamps glow from `draw_lamp_glows`. Nothing there needs a solid: it all stands above y 320.
- The lawn's own tiles start at y 320, so `draw_range` must run down to 320 and `draw_foothill` lays the last row of road.
- `turf_tint(tx, ty)` is the lawn's colour; `dirt_edges` takes it so road edges match the grass round them. In winter `dirt_edges` uses the `n` pieces, everywhere.
- The pass's cart stop is at (1424, 392), beside the road. Run tools/bake_map.sh after changes here.

## v2.2: the bed, the way Stardew does it
- All in world_core.gd under "the bed (v2.2)": `BED`, `bed_mattress`, `bed_at` (where you lie), `in_bed`, `bed_blocked` (sides open, boards solid), `bed_tick` (walking on asks once; `bed_asked` resets when you leave), `get_in_bed`, `start_sleep_in_bed`, `pass_out`, `wake_in_bed`.
- `draw_in_bed` draws the hero's own sprite, then the bed's blanket (its rows from 18 down) over it. `shut_eyes` for sleepers. `dani_abed`: married with the big house, 10pm to 7am, she's in the left half and not on the farm.
- The day runs to 26.0 (`PASS_OUT`, 2am). `G.sleep_k()`: all your energy up to 24.0, then 25% less an hour, half at 2am; never below what you had left. `G.collapse(home)`: no fee in your own house.
- `s.time` can now be 24..26: use `fposmod(t, 24.0)` for "what hour is it", plain `s.time` for "later than".
- `s.abed`: saved overnight and not up yet, so loading puts you back in bed.
- The stove is `r:kitchen`, the bookshelf `r:plans` (house upgrades and furniture); the bed only sleeps.
- `menu_dy` moves a short menu down the screen; `open_menu` resets it.
- Shots: `bed`, `sleepbed`, `bedask`, `bedlate`, `beddani`, `passout`.

## v2.3: the Lost Temple (world_temple.gd, between world_pass and world.gd)
- `python3 -I tools/bake_temple.py project/art` bakes temple_ground.png and temple_gate.png (each with `_a`, `_w`), room_totems.png and temple.png (`tm_*`). It reads the Hollow's `sh_*` ruins from the atlas, so run bake_reaches.py first if you change those. Shapes in it = the `TM_*` constants.
- world_core.gd keeps the circles, their puzzle and `cross_temple`; it calls empty `draw_temple_*` functions that world_temple.gd fills in. TEMPLE_PROPS is gone.
- State: `tm_awake()`, `tm_waking()` (the circle that's calling, or -1), `tm_state()` (the words on the gate's prompt), `hall_open()` (once Ember's awake). The forecourt's wall lights, the channels, the braziers and the lights over the hall door all read `G.s.runes`; the keepers' four flames read `G.s.bosses`.
- Room "tmhall" (Hall of Totems): targets are `tot:0..3`. Don't use ids that begin `th:`, Thornwood has those.
- `COURT` can't be built on; `farm_migrate` step 2 pays back or moves what an old save had there.
- Folk tag `hall` = you've been in the hall. Wild foes roam the temple, so keep its middle ground open.
- Shots: `at_X_Y` takes `--runes` (all four awake, four guardians down), `--rain`, `--menu`.

## v2.4: totems
- Data and all the numbers: `TOTEMS` and the `tot_*` functions in g.gd. The words are built from the same numbers (`tot_always`, `tot_call_text`), so change a number there and the text follows. Saved: `s.totem`, `s.tot_ch` (charge, one each), flags `tot_deep0..3`, `s.altar_day`.
- `tot()` in combat.gd is now the totem on every floor. Before, it was spent after the day's first floor. Only the money side is once a day: `G.tot_first()` (`fight.toff`, `s.totem_day`).
- Fights: `totem_call`, `totem_tick`, `tot_fill`, `draw_totem_hud`. `tc_busy` marks the totem's own blows, which don't charge it. Out of doors: `totem_out_call` and friends in world_temple.gd.
- Button: `Inp.totem_tick(dt)` gives "tap" (next element), "call" (held 0.35 s, or G). G is a FIXED key. Call it once a frame, from one place.
- `Art.totem_badge` draws the ring and icon everywhere. Choosing, reading and deepening: `totem_menu`, `totem_ask` (world_temple.gd).
- Shots: combat `--shot --totem=N` with `--tfull`, `--tcall`, `--tpause`; hall `in_tmhall-560_340` with `--tot=N --mix`.

## v2.5: the seasons on what stands on the ground
- `python3 -I tools/bake_seasons.py project/art` bakes art/seasons.png and the atlas names `s:x`, `a:x`, `w:x` (summer, autumn, winter) for a piece `x`, each exactly the size of `x`. A piece without one looks the same all year. Then `python3 -I tools/bake_rooms.py project/art`, which builds the Glade, orchard and pasture pictures (`_a`, `_w`) from those pieces.
- `Art.piece` and `Art.piece_tl` swap by themselves: `Art.sea` is "" or the season's letter, set by `season_art()` in world_core.gd every frame. So draw `cl_oak1` and forget about it. `SEASON_ROOMS` lists the outdoor rooms; indoors, the cove, the isles and the fen stay as they are. combat.gd and hub.gd set it to "".
- A swapped piece loses any colour in its tint and keeps the lightness (`Art.sea_mod`): summer's green tints muddied the snow.
- To give a new plant its seasons add it to a list in bake_seasons.py: `TREES` (autumn colour; winter grows bare branches from the trunk), the pine list (`frost`), `ROOFS` (snow on the tiles, with how far down the picture the roof goes), `CAPS` (a rim of snow).
- The forest floor and paving edges use `turf_tint` now, so they match the lawn beside them. `on_cliff_face`: no tufts on the Brookside cliff.
- Village gardens (`draw_gardens`) are dug over in winter.

## v2.6: the Cinder Stair as one picture
- `python3 tools/bake_lava.py`, then `python3 -I tools/bake_cinder.py project/art`. The second bakes cinder_ground.png (walls of basalt columns, floor, ash, road, both flights of steps, dais, the lava's mouths) and cinder_runes.png (`dais_runes`, they breathe once the gate's open). One baked pixel = two world pixels, from `CINDER_AT`. It prints where the runes go: keep `CINDER_RUNES_AT` the same.
- It copies the shapes in the code: `cin_x0`/`cin_x1`, `CINDER_ROAD`/`_FEN`/`_LIFT`/`_LANDINGS`, `GATE`, and lava.json. Change one of those and bake again.
- `in_ravine`: no woodland floor or harbour ground there. `hot_ground`: no snow on what stands there.

## v2.7: what lives in the Descent (combat.gd, the section of that name)
- Five more foes in `TYPES`: bat, hound, eye (watcher), wisp (mender), shield. `ROSTER` says which realm keeps which, `FOE_CAP` how many at once, `FOE_SPR` their sheet and size, `FOE_TIP` the one line shown the first time (flags `foe_<kind>`). `roster(plan)` swaps them in from floor 2. bat/hound/eye/wisp think in `foe_think`; the shield uses the grunt's code and `shield_up` stops blows from the front (it turns slowly, and drops it to swing).
- `zones`: ground about to burst (`zone_add`). Watchers, guardians and the floor's own `vents` (from floor 6, `lay_vents`) all use it. Vents hurt foes too.
- Guardians: `MOVES` (by guardian) and `LAND_MOVES`, `boss_think` / `boss_move` / `boss_move_end`. Health is `G.guardian_hp`. A blow during a wind-up only staggers one every 4 s. Other foes' health by floor: `G.foe_tough`.
- Guardian rooms are drawn by `draw_guardian_room` from the realm's tiles; `draw_boss_bar` along the top; `draw_shot` for anything in the air.
- Totems: `G.tot_today()` is the one the Descent leans towards (each once in four days): first floor charged, fills 1.5x. Each call answers something: see `tot_call_text`.
- Balance: `combat.tscn -- --fights` prints seconds and half hearts lost for a practice fighter, old rules against new, by floor and totem. The tests keep the shape of it.
- Shots: `--fl=N --foes`, and on a guardian floor `--mv=K` for its K-th move.
- The desktop-layout warning card is gone (Jon confirmed X on the Deck). Options' Controller check stays.

## v2.8: the caves, the sea and the ground you fight on
- **Cave rooms**: `CAVES` and `cave_back()` in world_core.gd draw `art/cave_<room>.png` (640x360, at two to one) for the camp, sea cave, waterfall cave, choir, carvers' room and vault (`vault_b` until its floor is mended). Baked by `tools/bake_caves.py`; things you use are still drawn over the picture by the room's own code.
- **The cove's sea**: `draw_cove_sea()` in world_cove.gd. `sea_lay()` works out, a column at a time, how far down each distance in `SEA_D` from the shore is reached, and only again when the tide has moved. Pictures `sea_deep.png`, `sea_edge.png` from `tools/bake_sea.py`.
- **The Old Mine and the outer lands**: `draw_ground2(look)` in combat.gd (v3.6: the Descent too, see the end) lays `art/lands.png`, a row for each of `LOOKS` (mine1, mine2 from floor 10, mine3 from floor 20, then the five lands in `G.LANDS` order), from `tools/bake_lands.py`. `land_look()` picks the row, -1 for the Descent, the arena and the practice yard. Rock now fills the screen where there was black. A wall's face is two cells high, so `mine_fog()` shows the top of it with its foot. Nothing about what is solid changed.
- `--mineshot=N` takes a floor number. `cl_mine.png` stays: its rocks and ore are atlas pieces and three bake tools read it.

## v2.9: the Hartwood, and wild things
- **Wild animals** are world_wild.gd. `BEASTS` is what a kind is like (sheet, speeds, how far it sees, its hours, what it does); `HOMES` says who lives where: [place, kind, how many, centre, how far they stray, flag, winter only]. To put an animal somewhere add a row; the tests check there's room. `fauna` is who's about now. `st` is what each is doing and is the same word `G.NOTES` uses. `fa_near(a)` is how close you can get: still, creeping (hold block; `mount_mult` halves your pace), long grass (`fa_cover`), boots (`G.soft_foot`), the stone (`fa_calm`).
- `vx_tick` runs them, one or two collision checks each. Homes on the overworld fill within 1150 px and empty past 1500. Drawing: `fauna_ds(ds)` for a place that sorts its own (Thornwood, the cove, everything through `draw_zone_sorted`), `lx_ds` on the overworld, `vx_room_ds` for one-screen places. A new place needs nothing if it uses one of those.
- Animal prompts only show when nothing else does (`find_target`), and only for a note you haven't got.
- **Field guide**: `G.NOTES`, `s.notes`, `note_add`, `kinds_done`. It's a book in the Journal through `vx_books(books)`; `"long": true` on a cell gives the taller text box.
- Sheets: `python3 -I tools/bake_wild.py <Farm RPG pack>/Animals/Forest project/art` -> an/wl_*.png (six states of four facings, `Art.wild`) and wl_stone.png. Calls: `tools/bake_calls.py project/art/sfx`.
- **The Hartwood** is zone "hart", 2560 x 1920: `python3 -I tools/bake_hart.py project/art` (after bake_wild, which it takes the statue from) -> hart_ground.png, `_a`, `_w`, hart.png (`ht_*`). Shapes there = `HT_*`. Ways in: `th:hart` (top of Thornwood's grove) and `ht:in` (`HART_GATE`, foot of the pass, whose road is in bake_pass.py). The hall is `cave_hart.png` from bake_caves.py.
- **The white hart**: `hart_tick`, `HART_PATH`; dusk 5pm to 9pm, dawn 5am to 8am, once you've `soft_boots`; `hart_followed` parts the ivy. After that he's about every other day. His way home must not double back on whoever's following.
- State: `s.notes`, `s.lick_day` (offering stone), `s.hall_day` (basin); flags hart_seen, soft_boots, hart_followed, hart_done, guide_full, ht_chest. Story `hart`. Decor `feeder` makes homes of its own (`fa_tables`, first three).
- Shots: `in_hart-X_Y`, `in_harthall-X_Y` with `--wild=<seconds>` (let them move first), `--notes`, `--guide`; `at_X_Y --feeder`.
- `map_at()` says where the map's red dot goes: override it for a zone whose way in isn't where it is.

## v3.0: the Lost Temple is its own map, and the farm runs on over the river
- **Where the temple is**: `TMAP` (5952, 0, 2560, 1792) in world_core, a long way east of the valley (`W` 5440) in the same coordinates. It is still "out of doors": `room == ""`, `area_of(p) == "temple"`. `TO` is how far everything moved from the old place; `WX` is the right-hand edge of everything. Loops over the valley use `W`, loops over all walkable ground use `WX`.
- In and out: `TGATE_F` (end of the temple road on the farm) and `TGATE_T` (west end of the road in), `cross_temple`. The forecourt is inside the map now, and the gate in its wall is just open.
- Its ground is one picture for the whole map (`tools/bake_temple.py`, `temple_ground*.png`), drawn by `draw_temple_floor`; the ground chunks are off there. `tm_d(p)` is how far a point is outside anywhere you can walk, and the bake shades the wood by the same shapes: change both together. `tm_make_trees` plants the wood.
- New there: the masons' yard (`TM_YARD`, `TM_ROUGH`), the still pool (`TM_POOL`: `in_water`, `cast_water`, fish from the "hollow" table, one light per awake circle in `draw_still`).
- **The map tab**: `map_pt(p)` moves anything off the picture to the end of the temple road. Use it for any new marker.
- **A scene that cuts elsewhere** (the first circle showing the Descent gate) sets `cs_from` to where you really are and moves P; the hero isn't drawn while it's set, and `run_cs` puts you back.
- **The farm** runs to `FARM_X1` (4480). World_land has the rest: `UP` is the river through it (own points, `up_*`; `river_d`, `draw_river`, `on_ford` pick by which side of the band you're on), `FBRIDGE`, `FFORD`, the meadow `HAY`, the field barn `FBARN` (`fbarn_menu`: flag `fbarn`, then the farm's own chest and bin) and `OAK_SEAT` (+15 energy a day, `oak_day`).
- `lane_line` lays slanting lanes wider, so they no longer break into islands.
- After any change to the land: `tools/bake_map.sh`. One zone as a picture: `tools/sweep_zone.sh`; the temple: `--shot=atlasb --atlasbox=5952,0,2560,1792`. The whole world on one sheet: `tools/world_map.py`.

## v3.1: Lower Town, and the Cinder Stair is its own map
- **The Cinder Stair** is `CMAP` (6016, 3584, 1408, 1196): exactly where it was, 5,440 px further east. `area_of(p) == "cinder"`, `in_cinder(p)`; still `room == ""`. lava.json and tools/bake_cinder.py / bake_lava.py keep the old coordinates; the game adds `CIN_DX`. Its ground is one picture, so the ground chunks are off there. In by `CGATE_V` (the Cinder Gate, foot of the high street), out by `CGATE_C`; `cross_cinder`, `cinder_top` draws the wall behind you.
- **Lower Town** is the ground between the old town wall (3576, now with a second gap at x 2900 on the end of Garden Lane) and its own wall, `LOW_Y1` (4400). The high street runs on down through it; Low Street crosses it at y 3936 and goes over `LBRIDGE` to the Harbour Road (`LOWER_WAY` is the strip you can walk through the wood). Buildings are ordinary `BUILD` rows, allotments are `VIL_GARDENS`, the fountain is `FOUNTAINS[1]`, roads are `EDGES` nodes og / low / lowS / lowW / innx / lowE.
- **The inn**: a routine stop of "inn" (`ROUTINE`) puts a villager indoors at a seat (`INN_SEATS`, `inn_guests`, at most five); `npc_at` says "inn", so they aren't out of doors as well. `INN_SUPPER` 30g for +60 energy and `INN_ROUND` 15g a head for +1 friendship, each once a day (`inn_day`, `round_day`). `RUMOURS` are [flag, line]: Nell only says it while the flag isn't set. Inside: `python3 -I tools/bake_inside.py project/art inn`.
- `bell_day`, flags inn_seen, bell_rung.
- The farming-year balance test now seeds the global random numbers: it used to wander by 700g from run to run.


## v3.2: the first bell
- **Story `bell`** ("Listen for the Other", stories.gd): Fenn, 2 hearts, needs flag `bell_rung`. The playing of it is in world_town.gd. Ring the Bell House after 7pm (`lis_day` = that day; `listening()`), then `vx_tick` has the lost bell answer every 5 s: `bell_low` by distance to `BELL_BANK`, a line saying which way when the distance band changes, and rings on `BELL_POOL`. Then Tolly (200g), a night, the haul (8am-6pm: `haul_bell` > `haul_choice` > `haul_end` > `haul_done`, `HAULERS`; backing out of the choice counts as "just pull"), Ashe, Brann (6 ore, 10 stone), a night, ring it again.
- Flags bell_found, bell_out (it's on the bank), bell_up, bell_answered, bell_home (done). `bell_hung()` puts the frame up at `BELL_FRAME`. After that a daily ring is +1 friendship with everyone.
- The Skerry's bell keeps its own day, `skbell_day`; it used to share `bell_day` with the Bell House, so ringing one stopped the other.
- **The Harbour Road's river bank** can be walked on (`harbour_walk`): it looked open and wasn't.
- Drawing: woodland shade fades out at clearings (`SHADE_RIM`), river banks are redrawn over the harbour's turf, harbour snow is as deep as the village's, the goal arrow is outlined.
- `tools/bake_town.py` makes town.png (tn_bell, tn_frame) and sfx/bell_low.ogg. Shots: `--story=ID,STAGE`, `--haul`, and `--at=` now work with at_X_Y.

## v3.3: ground that looks open is open
- **`OUT_LAND`** (world_core, above `room_blocked`): the walkable outline of the pasture, orchard, glade, fen and harbour, traced from the paintings. They used to share the indoor `RM_*` box. Each stops at y 630, where the hotbar starts. `HB_THINGS` are what's painted on the harbour beach.
- **`TRUNKS`**: pieces that are trees. Only the trunk is solid, and the tree thins to half when you're behind it. The orchard's fifteen trees are `room_pieces("orchard")` now, not part of the painting.
- `on_shore` runs up to the tree line behind the quay's houses; the lawn by the first bell is walkable.
- **Finding more of these**: `world.tscn -- --walkmask=<dir>` writes a mask per outdoor place; put half-size sweeps (`tools/sweep_zone.sh`) in the same folder and run `python3 -I tools/walkmap.py <dir>`: red is shut, yellow is shut but looks like ground. Judge by eye: it over-reports dark woodland. `test_out_land` checks each place is in one piece and everything that grows can be reached.

## v3.4: the Hollow Fen at full size
- Zone "fen", 2304 x 1600, world_fen.gd. Ground and pieces: `python3 -I tools/bake_fen.py project/art` -> fen_ground.png (`_a`, `_w`), fen.png (`fn_*`), fen_mist.png. `ISLES` and `WALKS` there = `FE_ISLES` and `FE_WALKS`. The one-screen fen, `FEN_POOLS` and `fen_deep` are gone. `FEN_ARCH` (world_reach) is on the north island; nothing in the fen is needed to get to it.
- **The lamp road**: `FE_LAMPS` (0 is always lit), flags `fen_l1`..`fen_l6`, `G.fen_lamps()`. `fe_fl` is the light you carry, 0 to 1. `fen_burn(dt)`: about 3 s at a walk, 13 s creeping, brought back within 110 px of a wisp (`wisp_at`). `fen_seen_k(p)` is how clear of mist a spot is.
- **The lamp house**: flag `fen_house` (`fen_clear()`). Daily: `s.fen_light` = the day; `G.fen_sight()` adds 3 tiles to the lantern in combat.gd `mine_reveal`.
- Story `lamps` (Odo, 2 hearts, needs `fen_seen`). Its end sets `fen_punt`: `FE_PUNT_WAY`, `glide_go(..., "punt")`.
- Fish: `G.OWN_FISH.fen`. The fen has seasons now (`SEASON_ROOMS`). Shots: `in_fen-X_Y --flags=... --flame`.
- The orchard has a summer picture (`room_orchard_s.png`): no blossom on the wild trees round it.

## v3.5: the Long Acre, the Underwood, the Winterless
- Art: `python3 -I tools/bake_under.py project/art` -> under_ground.png, vale_ground.png, under.png (`uw_*`). `ROOMS`/`WAYS` there = `UW_ROOMS`/`UW_WAYS`; the vale's superellipse and path = `vl_d`/`VL_PATH`.
- **The Long Acre** is part of the farm (area "farm", x > FARM_X1). `AC_FIELDS` sit on the plot grid (columns 81-88 and 90-97, rows 8-15 and 17-24); a field's soil only when `land(1..4)` (flags land1..land4). Jobs: `G.s.acre = {st, th: bitmasks, sl: sluices up}`. After any change call `acre_changed()` (solids, chunks, plot cache). The wood's solid rect is in `world_acre.lx_solids` now, not world_core. The cart ruts are drawn (`draw_ruts`), not lane cells: a lane cell would take the soil either side of it.
- **The vale**: room == "" and area "vale" (x >= 5852, BAND_Y0..3340; the Cinder Stair is below that). In draw_world it counts as `in_c` (nothing of the town's drawn) plus `in_v` (its floor, and draw_field). Season art is forced to spring, it never snows, `G.in_vale(k)` lets spring crops grow all year. Ringed with solids so you can't fly out.
- **The Underwood**: beds use `G.lode_ready("uwN")`, three days. `puffs_tick` (fa_v >= 125 sets them off), `cap_hop` (glide "hop", drawn `hop_z()` up), `MO_SWAPS` once a day each (`G.s.mo_day`).
- Missions: `"after": flag` hides one until the flag's set; `"give": [[seed, n]], "gives": text` pays in seeds-bag things; kinds "bits", "acre" (G.s.acre) and "plots".
- Size: `--measure` prints the soil: 1,565 squares (3,521 tiles) without the vale, 292 (657 tiles) in it.
- Tests: `test_acre`. Shots: `at_X_Y --plant` fills what can be tilled round you.

## v3.5.1: the polish audit
- How to audit an area: sweep it (`--shot=atlasz --atlasbox=x,y,w,h`, or tools/sweep_zone.sh), `--walkmask=<dir>`, tools/walkmap.py (yellow = looks open, isn't), then shots at play size in each season. `test_polish` holds what this one found.
- No barrels or crates as set dressing, anywhere: use pk_sacks / pk_pots. The keg (a machine) keeps its art.
- Vale: `vl_make_trees` stands the wood round it (nothing tall where a crown would hang over ground you use), `VL_THINGS` the set dressing. Acre: `AC_THINGS`. Underwood: `UW_THINGS`, `UW_ROOTS`. Temple: `tm_lawn` is the grass by the pool.
- Fringe bushes are `sh_bush` (has autumn and winter art), not g_n_fibre2. Fen mist: two sheets, jittered, so it can't line up in rows.
- v3.5.2 did the older places the same way. `jit(i, s)` (world_core) is the scatter to use for things laid in a line: `hash_f` with only one number moving climbs in steps. `HILL_WEST`, `QUAY_SCRUB` (world_land), `CV_TUMBLE` (world_cove) are the edges it added.

## v3.6: the Descent's own ground, and the menus
- **Ground**: `land_look()` is 0-2 the mine, 3-7 the lands (`LOOKS`, lands.png), 8-15 the Descent's realms in `dg_key()` order (descent.png). Both come from `python3 -I tools/bake_lands.py project/art`. A row of descent.png is 128 high: rock top x 0, face x 128, edges x 256, litter x 384 (six of 32x24); then the floors, 256 square, two to a row from x 448, and the seals, 192 square, from x 960. The old web tiles (dgt0/dgt1) are gone.
- Every room of the Descent, a guardian's too, goes through `draw_ground2`. `draw_seal` puts the realm's seal in halls 430 px or more each way, and under a guardian (kept faint: the warnings must be the brightest thing on the floor).
- **The dark**: `mine_fog` works out a value to a cell for the part on the screen and stretches it, so the lantern's edge is soft. `near` is `seen` and a cell more all round (`near_add`): the ground is drawn that far so the dark has something to fade over.
- Dev: `GODOT=<engine> tools/sweep_floor.sh out.png 0.5 --deepshot=N` is a whole floor as one picture; `combat.tscn -- --deepshot=N --time` prints what the ground and the dark cost.
- **Menus**: a menu with two or more pictures in it draws as a list (`menu_is_list`, `menu_row`): picture, name, price, note. The label is still one string, "name  price  (note)": two spaces end the name, a bracket starts the note. `menu_icon` works the picture out from the id; ids starting "__" are greyed. `MENU_WORDS` are the ids that stay plain.
- `who_sheet(who)` finds the face to put beside a line. New folk outside `G.NPCS` go in `WHO_FOLK`.
- Pictures for things no art pack has: `python3 -I tools/bake_icons.py project/art` -> things.png (`th_*`, `f_i_fert_*`, `f_i_crab_pot`, `f_i_geode`).
- Tests: `test_menus` (world), the "eight realms" group (combat).
- v3.6.1: the mine's and the lands' floors are 256 square too, from x 512 of lands.png. `tools/bake_road.py` paints five of the Long Road's pictures (camp, caravan, well, mirror, sharp) and `tools/bake_rims.py` puts a thin light rim round card creatures too dark to read: run both, in that order, after export_cards.py / modes_export.py. A card's tag ("Fights", "Next turn") sits under its name. The stones in the circles' puzzle are `pz_off<el>` / `pz_on<el>` (bake_icons.py), drawn by `draw_circle_pillar`, sorted under your feet.
- v3.6.2: the opening is `start_intro` in world_end.gd (`op` = who's about and what's lit; `opening_done` runs whether it's seen or skipped, and puts the clock back to 7am). New cutscene steps in `cs_tick`: "walk" (`cs_place`) and "dark"; a title of "logo|words" shows the game's logo. `--shot=intro` takes one picture a step (shot_intro_NN.png). `--clean` hides everything written on the screen, `--noflag=a,b` takes flags off an atlasz sweep: both for pictures to show people (tools/world_map.py).

## v3.7: the story, told to your face (world_tale.gd)
- **A guardian's goodbye**: `chapter_check()` pays and moves the chapter on at once, queues the guardian in `fw_q`, and `farewell()` -> `farewell_ask()` (a menu) -> `farewell_said()` -> `farewell_done()` plays it. Drawn in `draw_hud` while `fw >= 0`; `quiet` hides the clock and the dimming behind a question. Answers are kept in `G.s.fw` ("k0".."k3") and read with `fw_did(i)`: `ending_guests()`, `TOLD` (Wick, Brann) and the marigold by your door use them.
- A chapter's title is now the promise at its start: `FAREWELL[i].next`.
- **Circles**: `puzzle_tick` is Ember in order, Tide backwards, Gale within `GALE_T` a stone, Stone standing `STONE_T`. `puzzle_want()` is the next stone.
- **Lending a hand**: a "wait" stage in stories.gd with a `"hand"` ({npc, do, say x3, fin}) puts "Story: lend a hand" on that villager. Three timing jobs, two hours, 8 energy, and the wait's over. Wick's spring, Brann's forge and Tolly's chain have none on purpose.
- **Missions**: `d` is the hook, `G.MISSION_END` is what's said when you claim it (`mission_paid`).
- The timing games (`fs.fair`) no longer draw a fishing rod.
- Fifty years: every date in the story counts from the Calling, fifty years ago. A test looks for "hundred years".
- Dev: `--shot=tale_<guardian>_<a|q|s|e|t>`, `tale_hand`, `tale_give`, `tale_gate`, `tale_door`. Tests: `test_tale`, `tale_play(answer)`.

## v3.8: storylines that ask you something (world_pick.gd), and the first week
- `PICKS[id]` = {story, st, pre, ask, opt}. A villager's step that ends in a question: give it `story` and the stage number `st`, and `story_talk` asks it when that stage is done. Anything else calls `pick_start(id)`. The answer is `G.s.pk[id]`, read with `G.pk(id)`; `G.s.pk_ask` holds a question that's been asked and not answered (it's asked again, after a reload too).
- What somebody says about it afterwards: `PICK_TOLD` (once, next time you talk), and Fk tag `pk_<id>_<answer>` for everyday lines.
- Two ways to pay for a "bring" step: `alts` on the stage in stories.gd, `St.npc_act(npc, id, alt)`.
- Legendary fish: the first one is a question (`leg_caught`); `G.leg_landed(k, free)`; flags `trophy_<k>` or `freed_<k>`; `G.freed_in(water)` makes bites 15% sooner. A story's `reward.free` is its ending if you let it go (`St.done_text`).
- While a question's up (`asking`) the world stays lit, and what it's about is drawn in it by `draw_hud`; the menu keeps off whoever's asking.
- Tutorial: eight steps, watering and bed among them, kept in `s.tut_i` so it survives a reload. Letters on days 2, 5 and 7 (`place_mail`) for whatever you haven't tried.
- Dev: `--shot=pick_<question>`, `pick_kid`, `pick_shelf|home|next`, `pick_arch`. Tests: `test_picks`.

## v3.9: the first fortnight
- `world.tscn -- --fortnight` lives a new player's first 14 days three ways (farms, fishes, mines) under the game's own prices, energy and unlocks, and prints what's new each day and what they can buy. `fortnight(style)` in world.gd; `test_fortnight` keeps it: nothing new on no day, the fisher under 2.6 times the farmer.
- **Fishing**: a cast costs `CAST_EN` (less with a better rod). The bin pays full price for the day's first six fish, half for the next six, then a fifth (`FISH_CURVE`, `fish_split`, `s.fish_sold`), the dearest first. Anything new that calls `start_fish` must cope with `fs` being empty: you may be too tired.
- **The season turning**: `G.too_late(crop)` (seed list, and as you plant), `G.doomed()` (the last morning's news), Marta's letter two days ahead.
- **Letters**: `place_mail` has one for most days up to 13, each only if you haven't been. `day_mail` clears yesterday's weather, luck and birthday notes.
- Dev: `--shot=seedlate`.

## v4.0: the year (world_fest.gd)
- `fe` is the festival you're in the middle of (`k` = plant / derby / harvest / lantern), empty otherwise. `fe_on()`, `fest_at()` (where to go: the derby's board is by the pond), `fest_open()` (9am to 8pm, Lantern Night 6pm to midnight). Wandering off ends it without using it up.
- On the 11th everyone turns out (`npc_goal_at`), so tests that want ordinary routes shouldn't use a day 11. It never rains (`G.roll_weather`; winter's gets snow).
- Target ids start `ft:`. (`fe:` is the Hollow Fen's.)
- Seed Swap: `SWAP` clues, `swap_give`; what you got right grows in the bed by the well (`G.s.fe_bed`) until autumn. Derby: 90 s, `derby_tick` reads `G.catches_n` / `G.catch_cm`. Harvest Fair: `fair_marks` scores three things for three judges; ribbon in `G.s.ribbon`. Lantern Night: `fe_follow` keeps the line behind you, `fe_lans` is where every lantern is, `lan` draws one; the name is kept in `G.s.lan_name`.
- `season_turn()` plays once on the first morning of a season (`TURN`, `G.s.turned`).
- Pictures: `--shot=fest_<plant|derby|harvest|lantern>_<see|go|end>`, `--shot=turn_<0-3>_<say|title>`.

## v4.1: the back half of the year (world_year.gd)
- `world.tscn -- --year` lives 56 days as somebody who does a bit of everything (`fortnight(3, 56)`, `year_day`) and prints what's new each day. `test_year` keeps it: nothing empty, and at least 18 of the last 28 days with something of their own.
- `ask(title, items, cb)` is a menu that has to be answered: backing out puts it up again. More than four rows and it goes in the middle of the screen.
- **The wood** (St "wood", autumn): `OAK`, `s.oak_n`, `OAK_HAND` (uses world_tale's `hand` with id "oak"), then `wood_meet` > `wood_who` > `wood_with` > `wood_done`. `s.wood` = [[who moved, whose house] x2]. In winter `lodge(id)` is the house they're in; `npc_home`, `host_in` and `npc_whereabouts` ask it, and `guest_at(house)` finds them somewhere to stand. `GOOD` pairs have their own lines; the rest are made from `HABIT` and `HOSTS`.
- **The tales** (St "tales", winter): `tale_now()` is whose turn it is tonight, after 6pm, never on the 11th. The eleventh is yours: `own_tales()` offers what you've really done, `s.tale_own` keeps it.
- **The white night**: `wn_due()` (winter, from the 8th, 5pm to 10pm, not the 11th), `wn_tick` (warmth, gusts, the barking), `MP_LAMPS` are where it's warm. It's drawn at the end of `draw_pass`. Losing isn't failing: flag `wn_lost`, same ending, different words. The clock stands still while it's on.
- `place_mail` rows can have a fifth thing: which way has to be open first. New storylines are offered one a morning.
- Pictures: `--shot=yr_<oak0|oak4|meet|pair|stump|door|home|tale_ID|own|lamp|go|gust|found|back>`.

## v4.2: making it instead of fetching it (world_make.gd)
- A "bring" stage, or one of its `alts`, can have `"work": {do, say x3, fin}`: three goes at the timing bar, 2 hours, 8 energy, and only then is it paid for (`work_go` > `hand_next` > `work_paid`). Walk off halfway and nothing's spent. `"pk"` on a stage with `alts` is the name the answer is kept under (`bridge`, `fence`, `spring`, `dome`, `rope`).
- `pick_after(sid, stage)` asks a PICKS question when the step was paid for from a menu.
- `MIX[story]`: the baits. `parts` in the right order, `no` = why not yet. Right first go sets `mix_<story>`: that fish's wait is halved (`mixed_for`).
- New PICKS: `basket` (Marta, read by `price_scene`), `dark` (Wick, `wick_night`), `stone` (Pip, `wk:names`), `bow` (Tolly, `draw_lamp_glows`), `newt` (Odo, `newt_at`).
- Still plain on purpose: the last of the planking (seat), hanging the bell, and Tolly's boat (sheet). They're followed by something.
- `only_story(id)` in the tests puts every other storyline away first.
- Pictures: `--shot=mk_<alts|work|mix|bow|newt|crew|reed>`.

## v4.3: foes you can see, and that swing
- **Monster sheets**: `mon/<key>.png` is five kinds of row (walk, idle, hurt, die, attack). The `tr_` ones have FOUR facings of each, so a row is `blk * up` (`up` in mon.json; 4 or 1). Until now they were read as one, so everybody in the Descent stood still through a wind-up and sixteen of them went blank at the end of it.
- (v4.3.1: the watcher keeps its beam frames to itself, because its attack is the ground, not a beam.) `Art.mon` states: walk, idle, wind (up to the blow), hit (the blow onwards), stun, die. `hit` in mon.json is the frame the blow lands on. `draw_enemy` picks them; a death is an fx of kind "die".
- `python3 -I tools/bake_foe_rims.py project/art` after adding or changing a sheet: bakes the light edge `mon/rim_<key>.png` (stronger for darker creatures) and writes `up` and `hit` (`BLOW` holds the ones set by eye). The edge's colour by realm is `RIMC` in combat.gd.
- `Art.glow(ci, at, r, colour, alpha)` is the one soft light. Don't stack circles for it: this is one picture instead of nine shapes.
- Measuring: `combat.tscn -- --fl=N --foes --contrast [--anim=wind|hit|die]` prints how far each foe stands off the floor behind it (lightness ratio, colour distance) and saves shot.png. Under 1.35 and under 0.16 is one you'd lose on a small screen. `--perf --perfzone=a,b` takes a list, and has the festival, white night and inn scenes.
- `--year --two` lives two years. Season mornings have other lines from year two (`turn_line`); `year_scene` is the morning you've been there a year.
- Timing bars name the button in your hand: write "press Interact" in the text and `draw_timing` swaps it.

## v4.4: people use their hands
- **Hero sheets** are 17 rows of four facings (down, up, right, left): 0 walk, 1 idle, 2 hurt, 3 collapse, 4 sword, 5 hoe, 6 chop, 7 dig, 8 water, 9-12 fishing, 13 catch, 14 stroke, 15 pick, 16 run. **Row 14 is the odd one: right, right, left, left.** `Art.hero_act` sorts that out, so never index it yourself. There is no row 17 and up: `ACTS` used to have four that pointed there, and clearing thorns drew nobody.
- In a fight, set `Art.pose` ({p: "" / "hurt" / "down", down_ms, step, k}) before `hero_fight` / `totem_fight`; `fight_fr` picks the frame. `swing_fr(n, u, step)`: the ten-frame swing is two blows, 1-5 and 6-9; the third of a combo is both. Hurt uses frame 2 only (1 and 3 are white flashes). In the wilds `draw_me` does the same with `w_combo`, `w_kind`, `w_hurt_fx`, `w_down`.
- `results_up()`: the Defeated panel waits `DOWN_T` ms, and no button dismisses it before then.
- Villagers: `TRADE` is what each shopkeeper does while you're more than 118 px off (`draw_worker` > `Art.worker`). `Art.SOME_ROWS` says which sheets lack which rows; `test_poses` checks it against the pictures.
- `python3 -I tools/bake_work.py project/art/chars` gives Marta, Wick, Tolly and Ashe rows 6, 10, 14 and 15: the farmer's body in their colours with their own head. `bake_folk.py` now keeps every row for the straw hats. Brann has no matching body: he stands, and the hammer moves.
- Pictures: `--shot=po_<smith|healer|museum|stable|market|elder|glade|guild|harbour|fish|petl|petr|oak|wild|down>`; combat `--fl=1 --foes --tot=0-3 --pose=<s1|s2|s3|spear|hammer|hurt|down>:<0-9>`.

## v4.5: you can hear it coming
- **Foes**: `foe_says(e)` (combat.gd) plays `FOE_CUE[type]` once when a foe's state changes to wind, chargewind or cast, and `foe_rush` when a charge goes off. `foe_sfx(id, at, db)` fades with distance and is silent past 720 px. A new kind of foe needs a row in `FOE_CUE` (`test_cues` checks). Also: `foe_see` when one wakes, `foe_miss` when a swing goes past you, `vent` a second before a vent bursts.
- **Guardians**: `mv`, the count to the next big move, now runs during wind, recover and stun too (`MOVE_RATE`). It used to run only in chase, so close up you saw about one a fight. `--fights --guardians [--rate=N]` prints seconds, half hearts and moves per fight.
- **Places** (world_ear.gd): stone or boards comes from `ROOMS[r].fl` (`STONE_FL`); a fire from a `fu_fire` or `fu_stove` in the room (`has_fire`, plus `FIRE_ROOMS` for fires in the picture). `way_sound(r)`: a door, steps for a cave, nothing for a wood or a beach.
- **Jobs**: `JOB_SAYS` (world_tale.gd) is keyed by the job's title. A new `hand` or `work` needs a row (`test_ears` checks).
- `world.tscn -- --ears` prints what's underfoot, all round and playing in every place. New sounds are at the end of tools/bake_sfx.py: `python3 -I tools/bake_sfx.py <wavs> project/art/sfx foe_ vent` bakes only those.

## v4.6: they get to have a go
- **Reach**: grunts, brutes and shieldbearers start a swing from `reach + r * 0.4 + lunge * LUNGE_IN`. Before, they waited until they touched you, which your own reach never let them do. `test_reach` checks. `combat.tscn -- --tally [--lunge=N]` prints what each kind of foe gets round to before it dies, per foe ("never" = died without starting an attack).
- **Wilds** (world_core.gd): `W_START` is where a wild foe starts its swing; it takes a last step in as it lands. `wild_archer(m)` (any kind ending "archer") keeps its distance and looses `w_shots`; guard stops one, a parry sends it back as one of your `w_arrows`, a roll goes through it. `wild_sim(n)` in world.gd prints BALANCE wilds.
- The flicker after a hit waits for the wince and the fall (`w_hurt_fx`, `w_down`; `hurt_fx`, `state` in combat).
- Pictures: `--shot=wa_<aim|shot>`.

## v4.7: who's out, and who they're with
- **Weather** (`npc_goal_at`, world_core.gd): a storm keeps everybody in; rain lets them out 11:30-13:30 and 17:00-19:00; snow doesn't stop anybody. Gatherings still want clear weather.
- **Calls** (folk.gd): `CALLS` is [who, who, node, from, till]; `call_today()` takes the next pair who are both free (`call_free`: fair, festival, rain, stall, day off, birthday, gathering). It's in `gather_line()`, so the Journal and Nell say it. A new pair in `CHATS` whose rounds don't cross needs a row; `test_round` fails if any exchange can't be overheard.
- **The inn**: `npc_spot(id)` is where you can see somebody (INF if you can't); world_town.gd answers for the inn's seats, so `chat_tick` and the bubbles work in there. `CHAT_NEED` tag "inn": only in the Last Lamp.
- `world.tscn -- --haunts` walks two years: seconds a day each exchange could be overheard, every call, and the lines nobody would hear.
- The well, the fountains and the hall's statue are in the y-sort list. Nobody's standing spot is behind the well.
- `python3 -I tools/bake_nobarrels.py project/art` paints out the barrels and the crate in the pack's own pictures (boathouse, dock and its winter copy "w:a12_dock", fish market). Look at a building's picture for these, not only at the pieces.
- `"dx"` on a BUILD row is how far its door is from the middle: the stepping stones follow it.
- Pictures: `--shot=ov_<inn|call|snow|well|fount|boat|crane|elder>`.

## v4.8: what's in front of what
- **Anything that stands up goes through `up(piece, at, scale, mod, dy)` or `upf(y, callable)`** (world_core.gd), from any draw function in the moving part of the frame. They queue it for the y-sort. `Art.piece(self, …)` straight away is only for things that lie flat: people walk over the top of it. Not in the still part (`gs()`), which is baked: `up_lost` counts those and should be 0. Garden hedges and the scrub by the farm's cliff moved out of the baked part to `low_scenery`.
- Rooms with their own list (cove, reach, thorn) call `up_take(ds)` before they sort, and set `Art.flat = false` before they draw it.
- **See-through**: `Art.thin(at, size)` fades any sorted piece at least 56 px tall and 44 wide while you're behind it (`Art.me` is where you are). Nothing to do per piece.
- **Bubbles**: `bub_rects(f)` places them: first to speak keeps their place, the rest go above.
- **Standing spots**: `HIDES` are the places `npc_stand` won't use because something would hide them. After moving anything near where people stop: the overworld `--shot=atlasz --audit`, then `world.tscn -- --lost` (prints who can't be seen, behind what).
- `world.tscn -- --tall=<audit.json>` lists tall things still drawn flat. Left on purpose: pools, floor hatches, cart track, flower beds.
- Place names go through `queue_tag`, so no tree covers them.
- `--perf --clutter` puts 400 things on the farm first. Pictures: `--shot=zs_<deco|front|house|orch|bub|board|birch|hedge|glade>`.

## v4.9: everything there is to read
- **The check**: `world.tscn -- --texts`, `combat.tscn -- --texts` and `hub.tscn -- --texts` open every menu, tab, page, prompt and message at three stages of the game and both text sizes, and print what's cut off (CUT), covered (UNDER, OVERLAPS) or off the screen (OFF). Run them under xvfb with the opengl3 driver, not `--headless`: headless reports the font's line height wrong. Nothing should print but the TEXTS lines. How it works: `Art.txt_on` notes every `ds`, `dms`, `paras`, `panel`, `button` and `tag`; `Art.txt_ui` is where the screen's own writing starts; `Art.txt_faults` compares.
- In the tests and the soak, `fits_in` (world_core.gd) measures every banner, speech, menu row, prompt and goal as it's used; `too_long` must stay empty.
- **Banner**: `banner_rect(f)`: up to `BANNER_W` wide and as many lines as it needs, under the goal. `banner_y()` moves it below the tutorial or a festival's packet. `toast(t, d)`: `d` is a minimum, it always stays up long enough to read. While a long one (over `LONG_S` letters) is up, short ones wait in `G.msgs`.
- **Bubbles** (`bub_rects`) stay on the screen, and go under somebody's feet if the banner or the clock is over their head (`bub_hid`).
- `Art.paras(...)`: several paragraphs in a box, as big as they'll all fit. Use it for any list of sentences; don't guess heights from letter counts.
- What's pinned wraps to three lines (`pin_text`); `pin_h` is how tall it is. The goal's arrow keeps clear of all of these.
- Map names avoid other places' dots, and stay on the map.
- Pictures: `--shot=tx_<bag|skills|valley|book|map|banner|talk>`, with an L on the end for large text.

## v5.0: said the first time it matters
- **Cards** (world_core.gd): `TIPS` {id: [heading, words]}; `tip_want()` decides which is wanted now, `tip_tick` checks a few times a second, `draw_tutorial` draws it in the tutorial's place. pick, sell, seeds, tired, pack. `G.s.tips` holds what's been done or put away (`G.tip_done`). Nobody who skipped the tutorial sees these. `card_up()` is true while there's a card or a tutorial step up: the banner and the goal's arrow move for it.
- **How to fight**: `G.LESSON`, three steps, each gone when you've done it (`G.lesson_did(i)`, from the wilds and from combat.gd). Shown to everybody until they've been down the mine or the Descent once. In the Descent it sits in the corner by the hotbar.
- **Buttons in words**: `Inp.say("{attack}")` and `Inp.bname("attack")` give the pad's button or the key, whichever you're using. `Inp.pname` is always the pad's: only for things that are about the pad. Don't write a key or a button into a string.
- The tabs and the Journal's sections can be clicked (`tab_rect`).
- `cards.tscn`, `cardbook.tscn` and `cardroad.tscn` take `--shot=<name> --texts` (the check from v4.9 instead of a picture); `cards.tscn -- --shot=every --texts` reads every card in hand, in a lane and every power. Only things behind a pop-up should print.
- Pictures: `--shot=tx_card<pick|sell|seeds|tired|pack|fight|tut>`; `combat.tscn -- --fl=1 --foes --fresh`.
