#!/usr/bin/env python3
# Exports the Summonforge starter decks (5 factions + tokens) from the web build into Descent:
# art/cards/<id>.png and art/cards/cards.json (stats, text, keywords, effect specs, sprite layout).
import json, re, glob, os
from PIL import Image

SF = '/tmp/claude-0/sf/'
OUT = '/home/claude/summonforge-descent/project/art/cards/'
os.makedirs(OUT, exist_ok=True)
html = open(SF + 'pub/index.html').read()
art = json.loads(re.search(r'^const ART = (.*?);?$', html, re.M).group(1).rstrip(';'))
lines = html.split('\n')

# effect specs, written by hand from the web build's card code (only what the starter decks use)
FX = {
  # ember
  'firebrand': {'cast': ['hit', 2]}, 'blastcharge': {'cast': ['hit', 2]}, 'flashfire': {'cast': ['hit', 4]},
  'witch': {'arrive': ['dmg_across', 2]}, 'drums': {'cast': ['atk_all', 1]},
  'drake': {'arrive': ['dmg_enemies', 1]}, 'inferno': {'cast': ['dmg_enemies', 3]},
  'fg_hedge': {'arrive': ['dmg_across', 1]}, 'sg_ashigaru': {'arrive': ['freeze_across']},
  # grove
  'wildgrowth': {'cast': ['ramp_draw']}, 'overgrow': {'cast': ['buff', 2, 2]},
  'packleader': {'arrive': ['summon_adj', 'wolf']}, 'bloom': {'cast': ['heal_draw', 5, 1]},
  # gloom
  'rat': {'fall': ['dmg_hero', 1]}, 'siphon': {'cast': ['siphon', 2, 2]}, 'priest': {'fall': ['draw', 1]},
  'rites': {'cast': ['sac_draw', 2]}, 'snare': {'cast': ['destroy']}, 'colossus': {'fall': ['summon_here', 'skeleton']},
  'tb_riptide': {'cast': ['bounce']}, 'tb_tides': {'cast': ['draw', 2]}, 'sg_scribe': {'arrive': ['draw', 1]},
  'sg_kunai': {'arrive': ['dmg_across', 1]},
  # dawn
  'dawn_friar': {'arrive': ['heal_hero', 3]}, 'dawn_warden': {'arrive': ['heal_units', 99]},
  'smite': {'cast': ['hit', 3]}, 'prayer': {'cast': ['heal_all', 4, 2]}, 'sacredtext': {'cast': ['draw', 2]},
  'fg_steam': {'arrive': ['salvage', 1]}, 'fg_infantry': {'fall': ['draw', 1]},
  'overclock': {'cast': ['power_ready', 2]}, 'assembly': {'cast': ['salvage_draw', 2, 1]},
  # burrow
  'an_frog': {'arrive': ['freeze_across']}, 'an_owl': {'arrive': ['draw', 1]}, 'an_raccoon': {'arrive': ['draw', 1]},
  'acornvolley': {'cast': ['hit', 2]}, 'forage': {'cast': ['heal_draw', 3, 1]}, 'callwarren': {'cast': ['critters', 2]},
}
FACS = ['ember', 'grove', 'gloom', 'dawn', 'burrow']
TOKENS = ['wolf', 'skeleton', 'critter', 'spareparts']

def field(b, k, kind='str'):
    if kind == 'str':
        m = re.search(r"\b" + k + r":(?:'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\")", b)
        return (m.group(1) if m.group(1) is not None else m.group(2)) if m else None
    if kind == 'int':
        m = re.search(r"\b" + k + r":(-?\d+)", b); return int(m.group(1)) if m else None
    if kind == 'list':
        m = re.search(r"\b" + k + r":\[([^\]]*)\]", b); return re.findall(r"'(\w+)'", m.group(1)) if m else []

cards = {}; decks = {f: [] for f in FACS}
for l in lines[816:1434]:
    m = re.match(r"\s*([A-Za-z0-9_]+):\{(.*)", l)
    if not m: continue
    k, b = m.groups()
    f = field(b, 'f'); tok = 'token:' in b
    if tok and k not in TOKENS: continue
    if not tok and (f not in FACS or "r:'" in b): continue
    c = {'n': field(b, 'n').replace("\\'", "'"), 'f': f, 'c': field(b, 'c', 'int'), 't': field(b, 't'),
         'tg': field(b, 'tg') or 'none', 'x': (field(b, 'x') or '').replace("\\'", "'")}
    if c['t'] == 'unit':
        c['a'] = field(b, 'a', 'int'); c['h'] = field(b, 'h', 'int'); c['kw'] = field(b, 'kw', 'list')
    if c['t'] == 'gear':
        m2 = re.search(r"eq:\{([^}]*)\}", b); e = {}
        for kv in re.findall(r"(\w+):'?(\w+)'?", m2.group(1)): e[kv[0]] = int(kv[1]) if kv[1].isdigit() else kv[1]
        c['eq'] = e
    if tok: c['token'] = 1
    c.update(FX.get(k, {}))
    a = art.get(k, {})
    c['art'] = {kk: a[kk] for kk in ('sheet', 'dead', 'fx', 'ar', 'iw', 'ih', 'il', 'spell', 'item', 'n') if kk in a}
    cards[k] = c
    if not tok: decks[f].append(k)

# every effect a card relies on must be covered by a spec, or the Godot side would silently do nothing
missing = [k for k, c in cards.items() if (('Arrive' in c['x'] or 'Fall' in c['x'] or c['t'] == 'spell') and not any(q in c for q in ('arrive', 'fall', 'cast')))]
assert not missing, missing

# art: the replaced sheets from new/, everything else from the extracted web art
srcs = {os.path.basename(p).split('.')[0][3:]: p for p in glob.glob(SF + 'img/_a-*')}
for k in cards:
    p = SF + 'new/' + k + '.png'
    if not os.path.exists(p): p = srcs.get(k)
    if not p: print('no art', k); continue
    im = Image.open(p).convert('RGBA')
    if not cards[k]['art'].get('sheet'):
        im.thumbnail((256, 256), Image.LANCZOS)
    im.save(OUT + k + '.png', optimize=True)

json.dump({'cards': cards, 'decks': decks}, open(OUT + 'cards.json', 'w'), indent=0)
print(len(cards), 'cards', {f: len(v) for f, v in decks.items()})
