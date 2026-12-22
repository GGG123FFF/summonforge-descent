#!/usr/bin/env python3
# v83: swaps the beach, boxing, Wild West and low-resolution unit art for fantasy characters. Same ids, stats and rules; only name and picture change.
# Usage: units_v83.py <single character dir> <packs dir> <out dir> <out json>
import sys, os, glob, json, math
import importlib.util
import numpy as np
from PIL import Image, ImageOps
CH, PK, OUT, JS = sys.argv[1:5]; os.makedirs(OUT, exist_ok=True)
MED = PK+'/Pixelart_Medieval_Fantasy_Characters_Pack_1-3/Pixelart_Medieval_Fantasy_Characters_Pack/Characters/'
FPR = json.load(open('/tmp/claude-0/sf/fpres.json')) if os.path.exists('/tmp/claude-0/sf/fpres.json') else {}
box = lambda im: im.getchannel('A').point(lambda v: 255 if v > 40 else 0).getbbox()

def shear(im, k):
    w, h = im.size; e = int(abs(k)*h)+1
    return im.transform((w+e, h), Image.AFFINE, (1, k, -k*h if k > 0 else 0, 0, 1, 0), Image.NEAREST) if k > 0 else im.transform((w+e, h), Image.AFFINE, (1, k, -e, 0, 1, 0), Image.NEAREST)
def squash(im, d): return im.resize((im.width, max(1, im.height-d)), Image.NEAREST)
def red(im): a = np.asarray(im, np.float32).copy(); a[..., :3] = a[..., :3]*.5+np.array((235, 70, 60))*.5; return Image.fromarray(a.astype(np.uint8))
def still(im, h):
    im = im.crop(box(im)); k = h/im.height; k = round(k*2)/2 if im.height < 110 else k
    im = im.resize((max(1, round(im.width*k)), max(1, round(im.height*k))), Image.NEAREST if k >= 1 else Image.LANCZOS); d = max(2, im.height//50)
    return dict(idle=[im, squash(im, d//2), squash(im, d)], atk=[shear(squash(im, d*2), -.12), shear(im, .3), shear(squash(im, d), .1)], hit=[red(shear(squash(im, d), -.14))], dead=[im], fx=2)
def ch(n, h=138): f = glob.glob(f'{CH}/{n}/**/rotations/east.png', recursive=True)[0]; return still(Image.open(f).convert('RGBA'), h)
def fp(n, h=110, row=None, flip=False):
    im = Image.open(f'{PK}/freepixel_all/freepixel/{n}/idle.png').convert('RGBA'); r = FPR[n]; w, hh = im.width//r['nc'], im.height//r['nr']; q = r['row'] if row is None else row
    fr = [im.crop((c*w, q*hh, (c+1)*w, (q+1)*hh)) for c in range(r['nc'])]; fr = [f for f in fr if box(f)]
    s = still(ImageOps.mirror(fr[0]) if flip else fr[0], h); return s
def med(n, k=2):
    L = lambda p, c: [Image.open(f'{MED}{n}/{p}_{i}.png').convert('RGBA') for i in range(1, c+1) if os.path.exists(f'{MED}{n}/{p}_{i}.png')]
    idle = L('idle_sword', 3) or L('idle', 3); atk = L('attackWeapon1', 3) or L('attackUnarmed', 3); hit = L('hit', 1); dead = L('dead', 5)
    return dict(idle=idle, atk=atk, hit=hit or [red(idle[0])], dead=dead or [idle[0]], fx=0 if len(dead) > 1 else 2)
def mon(i, h):
    b = glob.glob(f'{PK}/craftpix-net-168163*/')[0]+f'Monster_{i}/PNG/PNG Sequences/'; g = lambda d: sorted(glob.glob(b+d+'/*.png'))
    def pick(a, n): return [a[round(j*(len(a)-1)/(n-1))] if n > 1 else a[len(a)//2] for j in range(n)]
    o = lambda ps: [Image.open(p).convert('RGBA') for p in ps]; I, A, D = g('Idle') or g('Walking'), g('Attack'), g('Dying')
    s = dict(idle=o(pick(I, 3)), atk=o(pick(A, 5)[1:4]), hit=[red(Image.open(I[0]).convert('RGBA'))], dead=o(pick(D, 5)) if D else o(I[:1]), fx=0); s['h'] = h; return s

def build(key, s):
    al = s['idle']+s['atk']+s['hit']+s['dead']; W = max(f.width for f in al); H = max(f.height for f in al)
    def pad(f):
        if f.size == (W, H): return f
        c = Image.new('RGBA', (W, H)); c.alpha_composite(f, ((W-f.width)//2, H-f.height)); return c
    for k in ('idle', 'atk', 'hit', 'dead'): s[k] = [pad(f) for f in s[k]]
    # the crop follows the living poses; a long weapon or fall may be trimmed, the body never is
    bs = [box(f) for f in s['idle']+s['atk']+s['hit']+s['dead']]; bs = [b for b in bs if b]
    x0, y0, x1, y1 = max(0, min(b[0] for b in bs)-1), max(0, min(b[1] for b in bs)-1), min(W, max(b[2] for b in bs)+1), max(b[3] for b in bs); fw, fh = x1-x0, y1-y0; k = 1
    if s.get('h'): ib = box(s['idle'][0]); k = s['h']/(ib[3]-ib[1])
    nw, nh = max(1, round(fw*k)), max(1, round(fh*k)); rs = lambda f: f.crop((x0, y0, x1, y1)) if k == 1 else f.crop((x0, y0, x1, y1)).resize((nw, nh), Image.LANCZOS)
    sh = Image.new('RGBA', (nw*5, nh*4))
    for r, q in enumerate(('idle', 'atk', 'hit', 'dead')):
        for c, f in enumerate(s[q][:5]): sh.alpha_composite(rs(f), (c*nw, r*nh))
    ib = [box(sh.crop((c*nw, 0, (c+1)*nw, nh))) for c in range(3)]; ix0 = max(0, min(b[0] for b in ib)-1); iy0 = max(0, min(b[1] for b in ib)-1); ix1 = min(nw, max(b[2] for b in ib)+1); bw, bh = ix1-ix0, nh-iy0
    e = {'n': 5, 'px': 1, 'bust': 0, 'spell': 0, 'sheet': 1, 'dead': len(s['dead'][:5]), 'ar': round(bw/bh, 4), 'iw': round(nw/bw*100, 3), 'ih': round(nh/bh*100, 3), 'il': round(-ix0/bw*100, 3)}
    if s['fx']: e['fx'] = s['fx']
    sh.save(f'{OUT}/{key}.png'); return e

JOBS = {
 # Grove
 'tb_netter': ('Orchard Lad', lambda: ch('village_kid_free')), 'tb_deckhand': ('Hearth Baker', lambda: ch('village_baker')), 'tb_angler': ('Trail Explorer', None), 'tb_imp': ('Fruit Gatherer', None),
 'tb_lad': ('Glade Leopard', lambda: fp('spotted-leopard', 84, flip=True)), 'w_root': ('Jungle Silverback', lambda: fp('gorilla', 124, 3)), 'gv_titan': ('Elder Tusker', lambda: fp('elephant', 112, 3)), 'fp_hunter': ('Greenhood Ranger', lambda: fp('retro-ranger', 112)),
 'gr_woodcutter': ('Timber Axeman', lambda: fp('viking-berserker', 112)), 'gr_turtle': ('Iron Tortoise Guard', lambda: ch('takeshi_iron_fortress')),
 # Dawn
 'tb_captain': ('Sky Corsair', lambda: ch('sky_pirate')), 'tb_netmaiden': ('Cloud Hunter', lambda: ch('cloud_hunter')), 'tb_icefisher': ('Guild Quartermaster', lambda: ch('guild_receptionist')), 'tb_diver': ('River Angler', None),
 'fp_dwarf': ('Steelclad Knight', lambda: med('Knight_Male')), 'fp_watchcap': ('Crown Halberdier', lambda: med('Kings_Guard_Female')), 'fp_sunking': ('Sun King Aldric', lambda: med('Paladin_Male')), 'fp_colossus': ('Azrak, Silver Champion', lambda: ch('azrak_the_dragonborn')),
 'fp_valkyrie': ('Azure Valkyrie', None), 'dw_prince': ('Star Sentinel', None), 'fg_golem': ('Iron Emperor', None), 'ap_smith': ('The Copper Smith', lambda: ch('copper_engineer')), 'dawn_friar': ('Wandering Friar', lambda: fp('cleric', 110)),
 # Ember
 'tb_champion': ('Hellblade Marauder', lambda: ch('hellblade_marauder')), 'uw_spear': ('Doom Vanguard', lambda: ch('doom_vanguard')), 'uw_archer': ('Emberscale Berserker', lambda: ch('dragon_berserker')), 'fp_gladiator': ('Fireplume Knight', lambda: med('Fire_Knight_Male')),
 'tb_eel': ('Dune Nomad', lambda: ch('nomad_warlord')), 'fp_centurion': ('Infernal Prince', lambda: ch('infernal_prince_free_character')), 'em_redcape': ('Redcape Duelist', lambda: fp('red-cape-warrior', 110)), 'em_redslime': ('Living Cinder', lambda: ch('inferno_blaze')),
 'lg_eye': ('Gazer Imp', lambda: mon(5, 84)), 'dh_gunner': ('Cutlass Raider', None),
 # Gloom
 'fy_hex': ('Hexwing Fiend', lambda: mon(4, 112)), 'w_eclipse': ('Eclipse Hunter', lambda: ch([d for d in os.listdir(CH) if d.startswith('bloodborne')][0])), 'tb_hatch': ('Mirror Witch', lambda: ch('the_mirror_girl')),
 # Burrowkin
 'hf_bee': ('Hive Stinger', lambda: mon(2, 100)), 'bk_possum': ('Snowpaw Husky', lambda: fp('husky-dog', 100, 2, True)), 'uw_fish': ('Barrow Collie', lambda: fp('border-collie', 92, 2, True)), 'tb_swordfish': ('Dune Cheetah', lambda: fp('cheetah', 86, 3)),
 'tb_octo': ('Mistveil Tiger', lambda: fp('white-tiger', 90, 2, True)), 'tb_anglerfish': ('Bullhorn Warden', lambda: fp('minotaur', 124, 6)), 'tb_turtle': ('Saddleback Bear', lambda: fp('bear-mount', 104, flip=True)), 'tb_jelly': ('Marsh Stinger', lambda: mon(1, 104)),
 'uw_siren': ('Hornscale Huntress', lambda: ch('dragon_huntress')), 'uw_serpent': ('Nightscale Stalker', lambda: ch('dragon_assassin')), 'bw_dino': ('Greenscale Squire', lambda: ch([d for d in os.listdir(CH) if d.startswith('young_dragon')][0])), 'dn_ptero': ('Skyclaw Rider', None),
}
if __name__ == '__main__':
    res = {'names': {k: v[0] for k, v in JOBS.items()}, 'art': {}}
    for k, (n, f) in JOBS.items():
        if f:
            try: res['art'][k] = build(k, f())
            except Exception as x: print('FAIL', k, repr(x))
    json.dump(res, open(JS, 'w'), indent=0); print(len(res['art']), 'sheets', len(res['names']), 'names')
