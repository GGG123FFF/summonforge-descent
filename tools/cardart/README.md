# Card art tools (not shipped)

- build.py: builds Summonforge 5x4 unit sheets (idle 3, attack 3, hit 1, death 1-5) from Jon's asset packs and writes the web build's ART layout numbers (ar/iw/ih/il, 1px pad, ground = frame bottom). Used for the Dec 2026 refresh of 38 lookalike/chunky cards.
- export_cards.py: exports the web card game's starter decks (5 factions + tokens) into project/art/cards (cards.json + <id>.png) for the Descent card table. Effect specs live in its FX table; it refuses to export a card whose Arrive/Fall/spell has no spec.

Paths inside point at the session's scratch folders (/tmp/claude-0/sf, /tmp/claude-0/sfpacks): unpack the packs and the web build's art there first.
