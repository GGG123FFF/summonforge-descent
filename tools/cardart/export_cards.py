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
# art added after the main list (v88: Object.assign(ART, {...}))
for m in re.finditer(r'^Object\.assign\(ART, (\{.*?\})\);\s*$', html, re.M): art.update(json.loads(m.group(1)))

# effect specs, written by hand from the web build's card code (only what the starter decks use)
FX = {
  # ember
  'firebrand': {'cast': ['hit', 2]}, 'blastcharge': {'cast': ['hit', 2]}, 'flashfire': {'cast': ['hit', 5]},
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
TOKENS = ['wolf', 'skeleton', 'critter', 'spareparts', 'thrall', 'sapling', 'spiderling', 'phoenix']

def field(b, k, kind='str'):
    if kind == 'str':
        m = re.search(r"\b" + k + r":(?:'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\")", b)
        return (m.group(1) if m.group(1) is not None else m.group(2)) if m else None
    if kind == 'int':
        m = re.search(r"\b" + k + r":(-?\d+)", b); return int(m.group(1)) if m else None
    if kind == 'list':
        m = re.search(r"\b" + k + r":\[([^\]]*)\]", b); return re.findall(r"['\"](\w+)['\"]", m.group(1)) if m else []

_st = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'strength.json')
STRENGTH = json.load(open(_st)) if os.path.exists(_st) else {}
RULES = [
 (r"^\(s\)=>\{ tribeBuff\(s,'dragon',u=>\{(.*)\},'[^']*'\); draw\(s,(\d+)\); \}$", lambda m: [['tribe_buff', 'dragon', 2, 1, 'ready'], ['draw', int(m[2])]]),
 (r"^\(s\)=>\{ eachUnit\(s,\(u,l\)=>\{ if \(has\(u,'undertow'\)\).*\}\); draw\(s,(\d+)\); \}$", lambda m: [['buff_kw', 'undertow', 1, 1, 'shield'], ['draw', int(m[1])]]),
 (r"^\(s\)=>eachUnit\(1-s,\(u,l\)=>\{ if \(has\(u,[\"'](\w+)[\"']\)\) dealUnit\(1-s,l,(\d+)\); \}\)$", lambda m: [['dmg_enemies_kw', m[1], int(m[2])]]),
 (r"^\(s\)=>\{ const p ?= ?G\.p\[s\]; if \(p\.maxEnergy<10\) p\.maxEnergy\+\+.*$", lambda m: [['max_energy']]),
 (r"^\(s\)=>heal\(s,(\d+)\)$", lambda m: [['heal_hero', int(m[1])]]),
 (r"^\(s,l\)=>buffOthers\(s,l,(\d+),(\d+)\)$", lambda m: [['buff_others', int(m[1]), int(m[2])]]),
 (r"^\(s,l\)=>freezeUnit\(1-s,l\)$", lambda m: [['freeze_across']]),
 (r"^\(s\)=>draw\(s,(\d+)\)$", lambda m: [['draw', int(m[1])]]),
 (r"^\(s,l\)=>\{ if \(G\.p\[1-s\]\.lanes\[l\]\)\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,(\d+)\); \} \}$", lambda m: [['dmg_across', int(m[1])]]),
 (r"^\(s,l\)=>\{ if \(G\.p\[1-s\]\.lanes\[l\]\) dealUnit\(1-s,l,(\d+)\); \}$", lambda m: [['dmg_across', int(m[1])]]),
 (r"^\(s\)=>\{ slashFX\(`h-\$\{1-s\}`,'\w+'\); dealHero\(1-s,(\d+)\); \}$", lambda m: [['dmg_hero', int(m[1])]]),
 (r"^\(s\)=>dealHero\(1-s,(\d+)\)$", lambda m: [['dmg_hero', int(m[1])]]),
 (r"^\(s\)=>eachUnit\(1-s,\(u,l\)=>freezeUnit\(1-s,l\)\)$", lambda m: [['freeze_enemies']]),
 (r"^\(s,l\)=>\{ if \(G\.p\[1-s\]\.lanes\[l\]\)\{ slashFX\(uk\(1-s,l\),'\w+'\); setStatus\(1-s,l,'(\w+)'\); \} \}$", lambda m: [['status_across', m[1]]]),
 (r"^\(s,l\)=>healUnits\(s,(\d+),l\)$", lambda m: [['heal_units', int(m[1])]]),
 (r"^\(s\)=>salvage\(s\)$", lambda m: [['salvage', 1]]),
 (r"^\(s\)=>salvage\(s,(\d+)\)$", lambda m: [['salvage', int(m[1])]]),
 (r"^\(s,l\)=>summon\(s,l,'(\w+)'\)$", lambda m: [['summon_here', m[1]]]),
 (r"^\(s,l\)=>\[l-1,l\+1\]\.forEach\(x=>\{ if \(x>=0 && x<4\) summon\(s,x,'(\w+)'\); \}\)$", lambda m: [['summon_adj', m[1]]]),
 (r"^\(s\)=>\{ heal\(s,(\d+)\); draw\(s,(\d+)\); \}$", lambda m: [['heal_hero', int(m[1])], ['draw', int(m[2])]]),
 (r"^\(s\)=>\{ draw\(s,(\d+)\); heal\(s,(\d+)\); \}$", lambda m: [['draw', int(m[1])], ['heal_hero', int(m[2])]]),
 (r"^\(s\)=>eachUnit\(1-s,\(u,l\)=>\{ slashFX\(uk\(1-s,l\),'\w+'\); setStatus\(1-s,l,'(\w+)'\); \}\)$", lambda m: [['status_enemies', m[1]]]),
 (r"^\(s\)=>eachUnit\(1-s,\(u,l\)=>setStatus\(1-s,l,'(\w+)'\)\)$", lambda m: [['status_enemies', m[1]]]),
 (r"^\(s,ln\)=>\{ eachUnit\(1-s,\(u,l\)=>\{ setStatus\(1-s,l,'(\w+)'\); \}\) \}$", lambda m: [['status_enemies', m[1]]]),
 (r"^\(s\)=>eachUnit\(1-s,\(u,l\)=>\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,(\d+)\); \}\)$", lambda m: [['dmg_enemies', int(m[1])]]),
 (r"^\(s\)=>eachUnit\(1-s,\(u,l\)=>dealUnit\(1-s,l,(\d+)\)\)$", lambda m: [['dmg_enemies', int(m[1])]]),
 (r"^\(s(?:,ln)?\)=>\{ eachUnit\(1-s,\(u,l\)=>\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,(\d+)\); \}\);? \}$", lambda m: [['dmg_enemies', int(m[1])]]),
 (r"^\(s,l\)=>\{ giveKw\(s,l,'(\w+)'\); giveKw\(s,l,'(\w+)'\); \}$", lambda m: [['kw_others', m[1]], ['kw_others', m[2]]]),
 (r"^\(s,l\)=>giveKw\(s,l,'(\w+)'\)$", lambda m: [['kw_others', m[1]]]),
 (r"^\(s\)=>\{ slashFX\(`h-\$\{1-s\}`,'\w+'\); dealHero\(1-s,(\d+)\); heal\(s,(\d+)\); \}$", lambda m: [['dmg_hero', int(m[1])], ['heal_hero', int(m[2])]]),
 (r"^\(s\)=>\{ slashFX\(`h-\$\{1-s\}`,'\w+'\); dealHero\(1-s,(\d+)\); salvage\(s,(\d+)\); \}$", lambda m: [['dmg_hero', int(m[1])], ['salvage', int(m[2])]]),
 (r"^\(s,l\)=>\{ if \(G\.p\[1-s\]\.lanes\[l\]\) freezeUnit\(1-s,l\); \}$", lambda m: [['freeze_across']]),
 (r"^\(s\)=>eachUnit\(1-s,\(u,l\)=>\{ dealUnit\(1-s,l,(\d+)\); setStatus\(1-s,l,'(\w+)'\); \}\)$", lambda m: [['dmg_enemies', int(m[1])], ['status_enemies', m[2]]]),
 (r"^\(s\)=>\{ eachUnit\(s,\(u,l\)=>\{ u\.burn=false; u\.poison=false; if \(u\.hp<u\.maxHp\).*heal\(s,(\d+)\); \}$", lambda m: [['cure'], ['heal_units', 99], ['heal_hero', int(m[1])]]),
 (r"^\(s\)=>eachUnit\(s,\(u,l\)=>\{ if \(u\.burn \|\| u\.poison\).*$", lambda m: [['cure']]),
 (r"^\(s\)=>\{ eachUnit\(1-s,\(u,l\)=>\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,(\d+)\); \}\); slashFX\(`h-\$\{1-s\}`,'\w+'\); dealHero\(1-s,(\d+)\); \}$", lambda m: [['dmg_enemies', int(m[1])], ['dmg_hero', int(m[2])]]),
 (r"^\(s\)=>\{ eachUnit\(1-s,\(u,l\)=>\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,(\d+)\); \}\); heal\(s,(\d+)\); \}$", lambda m: [['dmg_enemies', int(m[1])], ['heal_hero', int(m[2])]]),
 (r"^\(s\)=>buffOthers\(s,-1,(\d+),(\d+)\)$", lambda m: [['buff_others', int(m[1]), int(m[2])]]),
 (r"^\(s\)=>\{ buffOthers\(s,-1,(\d+),(\d+)\); draw\(s,(\d+)\); \}$", lambda m: [['buff_others', int(m[1]), int(m[2])], ['draw', int(m[3])]]),
 (r"^\(s\)=>\{ heal\(s,(\d+)\); healUnits\(s,(\d+)\); \}$", lambda m: [['heal_hero', int(m[1])], ['heal_units', int(m[2])]]),
 (r"^\(s,l\)=>eachUnit\(s,\(u,x\)=>\{ if \(x===l\) return; u\.shield = true;.*$", lambda m: [['kw_others', 'shield']]),
 (r"^\(s,l\)=>\{ buffOthers\(s,l,(\d+),(\d+)\); eachUnit\(s,\(u,x\)=>\{ if \(x!==l\) u\.ready ?= ?true; \}\); \}$", lambda m: [['buff_others', int(m[1]), int(m[2])], ['ready_others']]),
 (r"^\(s\)=>\{ const p=G\.p\[s\]; if \(p\.maxEnergy<10\).*$", lambda m: [['max_energy']]),
 (r"^\(s,tg\)=>hit\(tg,(\d+)\)$", lambda m: [['hit', int(m[1])]]),
 (r"^\(s,tg\)=>\{ const u=G\.p\[tg\.side\]\.lanes\[tg\.lane\]; const h=u\.maxHp-u\.hp; u\.hp=u\.maxHp; if \(!u\.kw\.includes\('armor'\)\).*$", lambda m: [['repair']]),
 (r"^\(s\)=>\{ draw\(s,(\d+)\); salvage\(s\); \}$", lambda m: [['draw', int(m[1])], ['salvage', 1]]),
 (r"^\(s,l\)=>\{ buffOthers\(s,l,(\d+),(\d+)\); giveKw\(s,l,'(\w+)'\); \}$", lambda m: [['buff_others', int(m[1]), int(m[2])], ['kw_others', m[3]]]),
 (r"^\(s,l\)=>\{ heal\(s,(\d+)\); giveKw\(s,l,'(\w+)'\); \}$", lambda m: [['heal_hero', int(m[1])], ['kw_others', m[2]]]),
 (r"^\(s,l\)=>\{ heal\(s,(\d+)\); buffOthers\(s,l,(\d+),(\d+)\); \}$", lambda m: [['heal_hero', int(m[1])], ['buff_others', int(m[2]), int(m[3])]]),
 (r"^\(s,l\)=>\{ const x=\[l-1,l\+1\]\.find.*summon\(s,x,'(\w+)'\); \}$", lambda m: [['summon_adj_one', m[1]]]),
 (r"^\(s,l\)=>\{ if \(G\.p\[1-s\]\.lanes\[l\]\)\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,(\d+)\); (?:if \(G\.p\[1-s\]\.lanes\[l\] && G\.p\[1-s\]\.lanes\[l\]\.hp>0\) )?setStatus\(1-s,l,'(\w+)'\); \} \}$", lambda m: [['dmg_across', int(m[1])], ['status_across', m[2]]]),
 (r"^\(s,l\)=>\{ if \(G\.p\[1-s\]\.lanes\[l\]\)\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,(\d+)\); \} draw\(s,(\d+)\); \}$", lambda m: [['dmg_across', int(m[1])], ['draw', int(m[2])]]),
 (r"^\(s,l\)=>\{ if \(G\.p\[1-s\]\.lanes\[l\]\)\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,(\d+)\); \} salvage\(s\); \}$", lambda m: [['dmg_across', int(m[1])], ['salvage', 1]]),
 (r"^\(s,l\)=>\{ if \(G\.p\[1-s\]\.lanes\[l\]\)\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,(\d+)\); \} slashFX\(`h-\$\{1-s\}`,'\w+'\); dealHero\(1-s,(\d+)\); \}$", lambda m: [['dmg_across', int(m[1])], ['dmg_hero', int(m[2])]]),
 (r"^\(s\)=>\{ let best=null; eachUnit\(1-s,\(u,l\)=>\{ if \(u\.atk<=(\d+).*destroyUnit.*$", lambda m: [['destroy_best_atk_le', int(m[1])]]),
 (r"^\(s,ln\)=>\{ eachUnit\(s,\(u,l\)=>\{ if \(l!==ln && CARDS\[u\.cardId\]\.f==='burrow'\)\{ u\.atk\+=(\d+); u\.hp\+=(\d+);.*$", lambda m: [['buff_burrow_others', int(m[1]), int(m[2])]]),
 (r"^\(s,ln\)=>\{ let b=null; eachUnit\(1-s,\(u,l\)=>\{ if\(!b\|\|u\.hp>b\.u\.hp\) b=\{u,l\}; \}\); if \(b\)\{ slashFX\(uk\(1-s,b\.l\),'\w+'\); dealUnit\(1-s,b\.l,(\d+)\); \} \}$", lambda m: [['dmg_toughest', int(m[1])]]),
 (r"^\(s(?:,ln)?\)=>\{ tribeBuff\(s,'(\w+)',u=>\{(.*)\},'[^']*'\);? \}$", lambda m: [['tribe_buff', m[1], int(re.search(r'u\.atk\+=(\d+)', m[2])[1]), int(re.search(r'u\.hp\+=(\d+)', m[2])[1]), ('ready' if 'ready=true' in m[2] else 'shield' if 'shield=true' in m[2] else 'drain' if 'drain' in m[2] else '')]]),
 (r"^\(s,ln\)=>\{ eachUnit\(1-s,\(u,l\)=>\{ slashFX\(uk\(1-s,l\),'\w+'\); dealUnit\(1-s,l,l===ln\?(\d+):(\d+)\); \}\); \}$", lambda m: [['dmg_enemies_across', int(m[2]), int(m[1])]]),
 (r"^\(s,ln\)=>\{ eachUnit\(s,\(u,l\)=>\{ if \(l!==ln\)\{ u\.atk\+=(\d+); u\.hp\+=(\d+);.*$", lambda m: [['buff_others', int(m[1]), int(m[2])]]),
 (r"^\(s\)=>eachUnit\(1-s,\(u,l\)=>\{ dealUnit\(1-s,l,(\d+)\); freezeUnit\(1-s,l\); \}\)$", lambda m: [['dmg_enemies', int(m[1])], ['freeze_enemies']]),
 (r"^\(s\)=>eachUnit\(1-s,\(u,l\)=>\{ if \(u\.atk<=(\d+)\)\{ slashFX\(uk\(1-s,l\),'\w+'\); bounce\(1-s,l,s\); \} \}\)$", lambda m: [['bounce_enemies_atk_le', int(m[1])]]),
 (r"^\(s\)=>\{ let b=-1, bv=-1; G\.p\[1-s\]\.lanes\.forEach.*bounce\(1-s,b,s\); \} \}$", lambda m: [['bounce_best']]),
 (r"^\(s,l\)=>\{ if \(G\.p\[1-s\]\.lanes\[l\]\)\{ slashFX\(uk\(1-s,l\),'\w+'\); destroyUnit\(1-s,l\); \} \}$", lambda m: [['destroy_across']]),
 (r"^\(s,l\)=>\{ const u = G\.p\[1-s\]\.lanes\[l\]; if \(u && u\.hp<=(\d+)\)\{ slashFX\(uk\(1-s,l\),'\w+'\); destroyUnit\(1-s,l\); \} \}$", lambda m: [['destroy_across_hp_le', int(m[1])]]),
 (r"^\(s,l\)=>\{ freezeUnit\(1-s,l\); draw\(s,(\d+)\); \}$", lambda m: [['freeze_across'], ['draw', int(m[1])]]),
 (r"^\(s,l,u\)=>\{ if \(!u\.reborn\)\{ summon\(s,l,'phoenix'\);.*$", lambda m: [['reborn']]),
 (r"^\(s\)=>eachUnit\(s,\(u,l\)=>\{ if \(has\(u,'undertow'\)\)\{ u\.atk\+=(\d+); u\.hp\+=(\d+);.*$", lambda m: [['buff_kw', 'undertow', int(m[1]), int(m[2]), 'shield']]),
 (r"^\(s\)=>\{ slashFX\(`h-\$\{1-s\}`,'\w+'\); dealHero\(1-s,(\d+)\); salvage\(s\); \}$", lambda m: [['dmg_hero', int(m[1])], ['salvage', 1]]),
]
def translate(code):
    for rx, fn in RULES:
        m = re.match(rx, code.strip())
        if m: return fn(m)
    return None
TRIBE_SG_X = re.compile(r"tengu|\boni\b|kitsune|crow|lantern|monk|yokai|priestess|yurei|archer|scribe|stoneguard", re.I)
def tribe_of(c, sg):
    if c['t'] != 'unit' or c.get('token'): return ''
    n = c['n']
    if re.search(r"dragon|drake|wyrm", n, re.I): return 'dragon'
    if sg and not TRIBE_SG_X.search(n): return 'samurai'
    if c['f'] == 'gloom' or re.search(r"yurei|skeleton|zombie|vampire|wraith|lich|ghost|mummy", n, re.I):
        if re.search(r"panther|steed", n, re.I): return 'beast'
        return '' if re.search(r"gorgon|troll|ooze|imp\b|witch|assassin|slayer|hunter|huntress|kraken|viper|mistress|thief|rogue|sniper|hatchling", n, re.I) else 'undead'
    if c['f'] == 'burrow' or re.search(r"wolf|hound|bear\b|boar|fox|lion|panther|bat\b|spider|toad|bull\b|werewolf", n, re.I): return 'beast'
    return ''
def grab(b, key):
    i = re.search(r"[{,]\s*" + key + r":", b)
    if not i: return None
    j = i.end(); depth = 0; k = j
    while k < len(b):
        ch = b[k]
        if ch in '({[': depth += 1
        elif ch in ')}]':
            if depth == 0: break
            depth -= 1
        elif ch == ',' and depth == 0: break
        k += 1
    return b[j:k].strip()
skipped = []
pools = {f: [] for f in FACS}
cards = {}; decks = {f: [] for f in FACS}
_a = lines.index('const CARDS = {'); _b = next(i for i in range(_a, len(lines)) if lines[i].startswith('};'))
# later blocks (v88's Legendaries) sit in their own Object.assign(CARDS, {...}); two-banner signposts (f2) are web only
_more = [l for l in lines[_b:] if re.match(r"\s*dq_\w+:\{n:", l)]
for l in lines[_a:_b] + _more:
    m = re.match(r"\s*([A-Za-z0-9_]+):\{(.*)", l)
    if not m: continue
    k, b = m.groups()
    f = field(b, 'f'); tok = 'token:' in b
    if tok and k not in TOKENS: continue
    if not tok and f not in FACS: continue
    rar = field(b, 'r')
    if rar and ('terr:' in b or 'set:' in b): skipped.append(k); continue
    c = {'n': field(b, 'n').replace("\\'", "'"), 'f': f, 'c': field(b, 'c', 'int'), 't': field(b, 't'),
         'tg': field(b, 'tg') or 'none', 'x': (field(b, 'x') or '').replace("\\'", "'")}
    if c['t'] == 'unit':
        c['a'] = field(b, 'a', 'int'); c['h'] = field(b, 'h', 'int'); c['kw'] = field(b, 'kw', 'list')
    if c['t'] == 'gear':
        m2 = re.search(r"eq:\{([^}]*)\}", b); e = {}
        for kv in re.findall(r"(\w+):'?(\w+)'?", m2.group(1)): e[kv[0]] = int(kv[1]) if kv[1].isdigit() else kv[1]
        c['eq'] = e
    if tok: c['token'] = 1
    if rar: c['r'] = rar
    c['tribe'] = tribe_of(c, 'sg:1' in b)
    if rar:
        for hk in ('arrive', 'fall', 'cast'):
            code = grab(b, hk)
            if code:
                ops = translate(code)
                if ops is None: skipped.append(k); print('UNTRANSLATED', k, hk, code[:160]); break
                c[hk] = ops
        else:
            pass
        if k in skipped: continue
    else:
        for hk, v in FX.get(k, {}).items(): c[hk] = [v]
    a = art.get(k, {})
    c['art'] = {kk: a[kk] for kk in ('sheet', 'dead', 'fx', 'ar', 'iw', 'ih', 'il', 'spell', 'item', 'n', 'paint', 'bust', 'px') if kk in a}
    if k in STRENGTH: c['s'] = STRENGTH[k]
    cards[k] = c
    if rar: pools[f].append(k)
    elif not tok: decks[f].append(k)

# v87's re-tune: stats and keywords laid over the top, in the order the page does it
TUNED = {}          # a card in both of the page's lists takes only the second one, as Object.assign does
def _tune(txt):
    for m in re.finditer(r"(\w+):\{((?:kw:(?:\[[^\]]*\]|undefined),?)?(?:a:\d+,h:\d+)?)\}", txt):
        k, b = m.groups()
        if k not in cards or cards[k]['t'] != 'unit': continue
        TUNED[k] = b
_t0 = html.index('const TUNE = {'); _t1 = html.index('Object.assign(TUNE, {'); _tune(html[_t0:_t1]); _tune(html[_t1:html.index('\n', _t1)])
for k, b in TUNED.items():
    if 'kw:' in b: cards[k]['kw'] = field(b, 'kw', 'list')
    if 'a:' in b: cards[k]['a'] = field(b, 'a', 'int'); cards[k]['h'] = field(b, 'h', 'int')

# every effect a card relies on must be covered by a spec, or the Godot side would silently do nothing
missing = [k for k, c in cards.items() if (('Arrive' in c['x'] or 'Fall' in c['x'] or c['t'] == 'spell') and not any(q in c for q in ('arrive', 'fall', 'cast')))]
assert not missing, missing
assert sum(len(v) for v in pools.values()) >= 454, 'cards have gone missing from the export'

# art: the replaced sheets from new/, everything else from the extracted web art
srcs = {os.path.basename(p).split('.')[0][3:]: p for p in glob.glob(SF + 'img/_a-*')}
# rules shared by several cards (".a-x,.a-y{...}") were extracted under their first name only
for cf in glob.glob(SF + 'pub/art*.css'):
    for rule in open(cf).read().split('}'):
        sel = rule.split('{', 1)[0]
        names = [x.strip()[3:] for x in sel.split(',') if x.strip().startswith('.a-')]
        if len(names) > 1 and names[0] in srcs:
            for n in names[1:]: srcs.setdefault(n, srcs[names[0]])
for k in cards:
    if '--data' in __import__('sys').argv and os.path.exists(OUT + k + '.png'): continue      # numbers only: leave the pictures be
    p = SF + 'new/' + k + '.png'
    if not os.path.exists(p): p = srcs.get(k)
    if not p: print('no art', k); continue
    im = Image.open(p).convert('RGBA')
    if not cards[k]['art'].get('sheet'):
        im.thumbnail((256, 256), Image.LANCZOS)
    im.save(OUT + k + '.png', optimize=True)

# v83's own pictures (scenes, new unit sheets, repainted full-art cards), the frames, the table backdrops and the card back
V83 = '/home/claude/art_out/'
for d in ('scenes', 'units', 'paint'):
    for p in glob.glob(V83 + d + '/*.png'):
        k = os.path.basename(p)[:-4]
        if k in cards: Image.open(p).save(OUT + k + '.png')
for p in glob.glob(V83 + 'frames/*.png'): Image.open(p).save(OUT + 'frame_' + os.path.basename(p))
for p in glob.glob(V83 + 'bg/*.png'):
    if 'valley' not in p: Image.open(p).save(OUT + 'bg_' + os.path.basename(p))
if os.path.exists(V83 + 'back.png'): Image.open(V83 + 'back.png').save(OUT + 'back.png')

# hero powers (the web build's pw_ cards, minus the Valley ones)
POW = {}
for l in lines:
    m = re.match(r"\s*(pw_\w+):\{(.*)\},?$", l)
    if not m or "f:'valley'" in m.group(2): continue
    k, b = m.groups()
    POW[k] = {'n': field(b, 'n').replace("\\'", "'"), 'f': field(b, 'f'), 'c': field(b, 'c', 'int'), 'tg': field(b, 'tg') or 'none', 'x': (field(b, 'x') or '').replace("\\'", "'").replace('\u2019', "'"), 'pas': 1 if 'pas:1' in b else 0}
json.dump({'cards': cards, 'decks': decks, 'pools': pools, 'powers': POW, 'skipped': skipped}, open(OUT + 'cards.json', 'w'), indent=0)
print(len(cards), 'cards', {f: len(v) for f, v in decks.items()}, 'pools', {f: len(v) for f, v in pools.items()}, 'powers', len(POW), 'skipped', len(skipped))
