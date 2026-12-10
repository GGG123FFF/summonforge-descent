#!/usr/bin/env python3
# Builds Summonforge 5x4 unit sheets: row0 idle (3), row1 attack (3), row2 hit (1), row3 death (1-5).
import json, glob, os, sys, io, base64
from PIL import Image

P = '/tmp/claude-0/sfpacks/'
FP = P + 'freepixel_all/freepixel/'
OUT = '/tmp/claude-0/sf/new/'
os.makedirs(OUT, exist_ok=True)

def strip(path, fw=None, n=None):
    im = Image.open(path).convert('RGBA'); W, H = im.size
    fw = fw or H
    n = n or W // fw
    return [im.crop((i*fw, 0, (i+1)*fw, H)) for i in range(n)]

def pick(frames, k):
    if len(frames) <= k: return frames + [frames[-1]] * (k - len(frames))
    if k == 1: return [frames[0]]
    return [frames[round(i*(len(frames)-1)/(k-1))] for i in range(k)]

def nonempty(frames):
    return [f for f in frames if f.getchannel('A').getbbox()]

def src_fp(name, row, flip=False):
    im = Image.open(FP + name + '/idle.png').convert('RGBA'); W, H = im.size
    fr = [im.crop((c*128, row*128, (c+1)*128, (row+1)*128)) for c in range(W//128)]
    fr = nonempty(fr)
    if flip: fr = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in fr]
    idle = pick(fr, 3)
    return dict(idle=idle, atk=idle, hit=[fr[0]], dead=[fr[0]], fx=3)

def src_strips(d, idle='Idle.png', atk='Attack_1.png', hit='Hurt.png', dead='Dead.png', fw=None, flip=False, ndead=5):
    def L(x): return nonempty(strip(os.path.join(d, x), fw)) if x else None
    I, A, Hh, D = L(idle), L(atk), L(hit), L(dead)
    s = dict(idle=pick(I, 3), atk=pick(A, 3) if A else pick(I, 3), hit=[Hh[0]] if Hh else [I[0]],
             dead=pick(D, ndead) if D else [I[0]], fx=(0 if A else 1) | (0 if D else 2))
    if flip:
        for k in ('idle', 'atk', 'hit', 'dead'): s[k] = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in s[k]]
    return s

def src_files(idle, atk, hit, dead, flip=False, ndead=5, fx=None):
    def L(ps): return [Image.open(p).convert('RGBA') for p in ps] if ps else None
    I, A, Hh, D = L(idle), L(atk), L(hit), L(dead)
    s = dict(idle=pick(I, 3), atk=pick(A, 3) if A else pick(I, 3), hit=[Hh[0]] if Hh else [I[0]],
             dead=pick(D, ndead) if D else [I[0]], fx=(0 if A else 1) | (0 if D else 2))
    if fx is not None: s['fx'] = fx
    if flip:
        for k in ('idle', 'atk', 'hit', 'dead'): s[k] = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in s[k]]
    return s

def seq(d, n=None):
    fs = sorted(glob.glob(os.path.join(d, '*.png')))
    return fs

def build(key, s, scale=1.0, smooth=False):
    allf = s['idle'] + s['atk'] + s['hit'] + s['dead']
    W = max(f.width for f in allf); H = max(f.height for f in allf)
    if any(f.size != (W, H) for f in allf):
        def pad(f):
            if f.size == (W, H): return f
            c = Image.new('RGBA', (W, H), (0, 0, 0, 0)); c.alpha_composite(f, ((W - f.width)//2, H - f.height)); return c
        for k in ('idle', 'atk', 'hit', 'dead'): s[k] = [pad(f) for f in s[k]]
        allf = s['idle'] + s['atk'] + s['hit'] + s['dead']
    # one crop for every frame so the animation never jitters; feet sit on the bottom edge
    x0 = min(f.getchannel('A').getbbox()[0] for f in allf); y0 = min(f.getchannel('A').getbbox()[1] for f in allf)
    x1 = max(f.getchannel('A').getbbox()[2] for f in allf); y1 = max(f.getchannel('A').getbbox()[3] for f in allf)
    x0 = max(0, x0-1); y0 = max(0, y0-1); x1 = min(W, x1+1)
    crop = lambda f: f.crop((x0, y0, x1, y1))
    fw, fh = x1-x0, y1-y0
    if scale != 1.0:
        nw, nh = max(1, round(fw*scale)), max(1, round(fh*scale))
        rs = (lambda f: crop(f).resize((nw, nh), Image.LANCZOS if smooth else Image.NEAREST))
        fw, fh = nw, nh
    else:
        rs = crop
    sheet = Image.new('RGBA', (fw*5, fh*4), (0, 0, 0, 0))
    for r, k in enumerate(('idle', 'atk', 'hit', 'dead')):
        for c, f in enumerate(s[k][:5]):
            sheet.alpha_composite(rs(f), (c*fw, r*fh))
    # layout numbers from the idle frames, same formula as the existing sheets (1px pad, ground = frame bottom)
    ib = [sheet.crop((c*fw, 0, (c+1)*fw, fh)).getchannel('A').getbbox() for c in range(3)]
    ix0 = max(0, min(b[0] for b in ib)-1); iy0 = max(0, min(b[1] for b in ib)-1); ix1 = min(fw, max(b[2] for b in ib)+1)
    bw, bh = ix1-ix0, fh-iy0
    ent = {'n': 5, 'px': 1, 'bust': 0, 'spell': 0, 'sheet': 1, 'dead': len(s['dead']), 'ar': round(bw/bh, 4),
           'iw': round(fw/bw*100, 3), 'ih': round(fh/bh*100, 3), 'il': round(-ix0/bw*100, 3)}
    if s['fx']: ent['fx'] = s['fx']
    sheet.save(OUT + key + '.png', optimize=True)
    return ent

M = '/tmp/claude-0/sfpacks/Pixelart_Medieval_Fantasy_Characters_Pack_1-3/Pixelart_Medieval_Fantasy_Characters_Pack/Enemies/'
D561 = glob.glob(P + 'craftpix-561178*/PNG/')[0]
TD = glob.glob(P + 'craftpix-net-168163*/')[0]
SAT = glob.glob(P + 'craftpix-net-131479*/')[0]

JOBS = {
    # lookalike pairs -> a character of their own
    'wolf':           (lambda: src_fp('squire', 7), 1),
    'dawn_guard':     (lambda: src_fp('guard-captain', 7), 1),
    'dawn_acolyte':   (lambda: src_fp('healer-priestess', 7), 1),
    'witch':          (lambda: src_fp('fire-mage', 7), 1),
    'thunderward':    (lambda: src_fp('druid', 7), 1),
    'dawn_templar':   (lambda: src_fp('knight', 7), 1),
    'sg_smokewalker': (lambda: src_fp('masked-assassin', 7), 1),
    'sg_kunai':       (lambda: src_fp('ninja', 1), 1),
    'c_frostwolf':    (lambda: src_fp('silver-wolf', 3, flip=True), 1),
    'c_nightwolf':    (lambda: src_fp('werewolf', 7), 1),
    'thrall':         (lambda: src_fp('zombie', 7), 1),
    'gm_ember':       (lambda: src_fp('adult-lava-monster', 1), 1),
    'sg_oni':         (lambda: src_fp('beast', 7), 1),
    'sg_stoneguard':  (lambda: src_fp('rock-golem', 7), 1),
    'em_redslime':    (lambda: src_fp('lava-hatchling', 3), 1),
    'sg_lantern':     (lambda: src_fp('necromancer', 7), 1),
    'sg_apprentice':  (lambda: src_fp('anime-samurai', 7), 1),
    'sg_ashigaru':    (lambda: src_fp('spearman', 7), 1),
    'sg_scribe':      (lambda: src_fp('monk', 1), 1),
    'sg_crowscout':   (lambda: src_fp('scout', 7), 1),
    'sg_archer':      (lambda: src_fp('archer', 7), 1),
    'dawn_paladin':   (lambda: src_fp('paladin', 3), 1),
    'thornling':      (lambda: src_fp('archer-ranger', 7), 1),
    'mender':         (lambda: src_fp('healer', 7), 1),
    'dawn_blade':     (lambda: src_fp('dragon-slayer', 7), 1),
    'dawn_warden':    (lambda: src_fp('centurion', 7), 1),
    'dawn_shieldbro': (lambda: src_fp('spartan', 7), 1),
    'sapling':        (lambda: src_fp('treant', 1, flip=True), 1),
    'c_shield':       (lambda: src_fp('guard', 1, flip=True), 1),
    'c_oath':         (lambda: src_fp('viking', 0), 1),
    # chunky low-res -> higher detail
    'dh_lilwiz':      (lambda: src_fp('merchant', 7), 1),
    'gl_robber':      (lambda: src_fp('hooded-thief', 1), 1),
    'bk_mouser':      (lambda: src_fp('orange-cat', 7), 1),
    'bk_kitfox':      (lambda: src_fp('red-fox', 7), 1),
    'sk_seeker':      (lambda: src_fp('void-walker', 7), 1),
    'gl_dragon':      (lambda: src_files([D561+'dragon/Idle%d.png' % i for i in (1, 2, 3)], [D561+'dragon/Attack%d.png' % i for i in (1, 2, 3, 4)], [D561+'dragon/Hurt1.png'], [D561+'dragon/Death%d.png' % i for i in (1, 2, 3, 4, 5)]), 1),
    'fn_faun':        (lambda: src_strips(SAT+'Satyr_3', idle='Idle.png', atk='Attack.png', hit='Hurt.png', dead='Dead.png'), 1),
    'bk_tonguefrog':  (lambda: src_files(seq(TD+'Monster_6/PNG/PNG Sequences/Idle'), seq(TD+'Monster_6/PNG/PNG Sequences/Attack'), seq(TD+'Monster_6/PNG/PNG Sequences/Attack')[-6:], seq(TD+'Monster_6/PNG/PNG Sequences/Dying')), 0.34, True),
}

if __name__ == '__main__':
    only = sys.argv[1:]
    res = {}
    for k, v in JOBS.items():
        if only and k not in only: continue
        fn, sc = v[0], v[1]
        smooth = v[2] if len(v) > 2 else False
        try:
            res[k] = build(k, fn(), sc, smooth)
        except Exception as e:
            print('FAIL', k, repr(e)); continue
    old = json.load(open('/tmp/claude-0/sf/newart.json')) if os.path.exists('/tmp/claude-0/sf/newart.json') else {}
    old.update(res)
    json.dump(old, open('/tmp/claude-0/sf/newart.json', 'w'))
    print(len(res), 'built')
