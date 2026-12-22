# Card art tools (not shipped)

- build.py: builds Summonforge 5x4 unit sheets (idle 3, attack 3, hit 1, death 1-5) from Jon's asset packs and writes the web build's ART layout numbers (ar/iw/ih/il, 1px pad, ground = frame bottom). Used for the Dec 2026 refresh of 38 lookalike/chunky cards.
- export_cards.py: exports the web card game's starter decks (5 factions + tokens) into project/art/cards (cards.json + <id>.png) for the Descent card table. Effect specs live in its FX table; it refuses to export a card whose Arrive/Fall/spell has no spec.

Paths inside point at the session's scratch folders (/tmp/claude-0/sf, /tmp/claude-0/sfpacks): unpack the packs and the web build's art there first.

v83 (Dec 2026): scenes.py + scene_list.py (spell, terrain and trap pictures), units_v83.py (unit sheets and new names), paint_v83.py (full-art fixes), backdrops.py (table backdrops), web_v83.py (puts them and the new screens into the web build). export_cards.py then copies the same pictures into Descent.
