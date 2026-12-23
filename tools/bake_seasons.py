#!/usr/bin/env python3
"""Bakes what stands on the ground in other seasons (v2.5): art/seasons.png and the atlas names "s:x" (summer), "a:x" (autumn)
and "w:x" (winter) for a piece x, each exactly the size of x. Art.season() swaps them in; a piece without one keeps its look.
  python3 -I tools/bake_seasons.py <project/art> [sheet.png]
Leaves are recoloured from the piece's own shading. In winter the broadleaf trees keep their trunks and grow bare branches,
evergreens are frosted, and everything else gets snow on whatever faces up."""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
A = sys.argv[1]; P = A + '/atlas.json'; at = json.load(open(P)); sheets = {}
for k in [k for k, v in at.items() if v['f'] == 'seasons.png']: del at[k]
def pc(k):
    v = at[k]; f = v['f']
    if f not in sheets: sheets[f] = Image.open(A + '/' + f).convert('RGBA')
    x, y, w, h = v['r']; return np.asarray(sheets[f].crop((x, y, x + w, y + h))).astype('float32').copy()
def lum(a): return a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
def ramp(l, st): return np.stack([np.interp(l, [s[0] for s in st], [s[1][k] for s in st]) for k in range(3)], -1)
def dn(m, n=1): o = np.zeros_like(m); o[n:] = m[:-n]; return o
def up(m, n=1): o = np.zeros_like(m); o[:-n] = m[n:]; return o
def leaf(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]; return (a[..., 3] > 0) & (g > r * 1.04) & (g > b * 1.03) & (g - np.minimum(r, b) > 9)
def pink(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]; return (a[..., 3] > 0) & (r > g * 1.18) & (b > g * 1.10)
def recol(a, m, st):                      # stretch the leaves' own shading over the new colours
    if not m.any(): return a
    l = lum(a); lo, hi = np.percentile(l[m], [2, 98]); t = np.clip((l - lo) / max(1, hi - lo), 0, 1) * 100; a[m, :3] = ramp(t, st)[m]; return a
GOLD = [(0, (70, 40, 22)), (35, (150, 88, 28)), (70, (214, 150, 44)), (100, (248, 212, 96))]
AMBER = [(0, (62, 30, 22)), (35, (142, 66, 26)), (70, (204, 108, 36)), (100, (240, 164, 70))]
RED = [(0, (54, 20, 28)), (35, (124, 38, 34)), (70, (184, 66, 44)), (100, (230, 118, 72))]
RUST = [(0, (48, 30, 26)), (35, (102, 62, 38)), (70, (152, 98, 50)), (100, (196, 142, 78))]
PLUM = [(0, (48, 20, 40)), (35, (104, 38, 60)), (70, (156, 62, 74)), (100, (208, 110, 100))]
OLIVE = [(0, (52, 50, 24)), (35, (96, 92, 34)), (70, (140, 130, 50)), (100, (186, 172, 84))]
STRAW = [(0, (92, 70, 38)), (50, (164, 134, 70)), (100, (222, 198, 122))]
LEAFY = [(0, (18, 48, 26)), (35, (38, 88, 36)), (70, (72, 134, 48)), (100, (128, 186, 80))]
COLD = [(0, (22, 36, 40)), (35, (44, 66, 62)), (70, (74, 98, 86)), (100, (120, 142, 126))]
WHITE = [(0, (138, 158, 190)), (40, (188, 204, 226)), (75, (228, 236, 246)), (100, (252, 254, 255))]
def nz(n, seed, amp, cell=5):
    r = np.random.RandomState(seed); q = r.rand(n // cell + 3); return np.interp(np.arange(n) / cell, np.arange(len(q)), q) * amp
def cap(a, seed, depth=4.0, run=3):       # snow on every edge that faces up
    h, w = a.shape[:2]; op = a[..., 3] > 90; top = op & ~dn(op); d = 1 + nz(w, seed, depth); o = a.copy()
    for x in range(w):
        for y in np.nonzero(top[:, x])[0]:
            e = y
            while e < h and op[e, x]: e += 1
            if e - y < run: continue
            k = int(min(d[x], (e - y) * .6))
            if y > h - 5: continue
            for j in range(k): o[y + j, x, :3] = (246, 250, 255) if j < max(1, k - 1) else (176, 194, 220)
            if k == 0: o[y, x, :3] = (226, 234, 246)
    return o
def frost(a, m, amt=.5):                  # an evergreen, or a hedge: snow where it's lightest, cold green underneath
    l = lum(a); cut = np.percentile(l[m], 100 * (1 - amt)); hi = m & (l >= cut); lo = m & ~hi; o = a.copy()
    o[lo, :3] = a[lo, :3] * np.array((.62, .74, .86)); t = np.interp(l, [cut, max(cut + 1, l[m].max())], [25, 100]); o[hi, :3] = ramp(t, WHITE)[hi]; return o
def opened(m, n):                         # only the solid parts of a mask
    e = m.copy()
    for dy in range(n):
        for dx in range(n): e &= np.roll(m, (-dy, -dx), (0, 1))
    o = np.zeros_like(m)
    for dy in range(n):
        for dx in range(n): o |= np.roll(e, (dy, dx), (0, 1))
    return o
def bits(a, least=40):                    # drop crumbs that touch nothing
    h, w = a.shape[:2]; op = a[..., 3] > 0; seen = np.zeros((h, w), bool)
    for y, x in zip(*np.nonzero(op)):
        if seen[y, x]: continue
        q = [(y, x)]; seen[y, x] = True; n = 0
        while n < len(q):
            cy, cx = q[n]; n += 1
            for ny in (cy - 1, cy, cy + 1):
                for nx in (cx - 1, cx, cx + 1):
                    if 0 <= ny < h and 0 <= nx < w and op[ny, nx] and not seen[ny, nx]: seen[ny, nx] = True; q.append((ny, nx))
        if len(q) < least:
            for cy, cx in q: a[cy, cx] = 0
    return a
def bare(a, m, seed, wd=3.4, tint=None, clean=None, reach=5):   # the trunk, and branches grown up through where the leaves were
    h, w = a.shape[:2]; n = m.sum(1); n[int(h * .72):] = 0; y0 = int(np.nonzero(m.any(1))[0][0]); y1 = int(np.nonzero(n > n.max() * .34)[0][-1]); wood = (a[..., 3] > 0) & ~m
    ty = clean if clean is not None else min(h - 6, y1 + int(h * .145)); xs = np.nonzero(wood[ty] & (lum(a)[ty] > 40))[0]; xs = xs if len(xs) else np.nonzero(a[ty, :, 3] > 0)[0]; cx = float(np.median(xs)); o = np.zeros_like(a); o[ty:] = a[ty:]; o[ty:ty + int(h * .08)][m[ty:ty + int(h * .08)]] = 0
    foot = m.copy(); foot[:int(h * .92)] = False; foot &= o[..., 3] > 0; o = recol(o, foot, WHITE)
    k = max(4, len(xs) * .5 + 2.5); xx = np.abs(np.arange(w) - cx)
    for y in range(ty, min(h, ty + int(h * .10))): o[y, xx > k + (y - ty) * .3] = 0       # the leaves' own dark outline hangs either side of the trunk
    cl = np.nonzero(m.any(0))[0]; x0, x1 = cl[0] + 1, cl[-1] - 1; r = random.Random(seed); segs = []; occ = np.full((h + 8, w + 8), -1, int); ids = [0]
    def grow(x, y, an, ln, wt, dp):
        me = ids[0]; ids[0] += 1; n_ = max(3, int(ln))
        for i in range(n_):
            an += r.uniform(-.08, .08); x += math.cos(an); y += math.sin(an)
            if x < x0 or x > x1 or y < y0 + 1: return
            if i > 3:
                ax, ay = int(x + math.cos(an) * 2.4), int(y + math.sin(an) * 2.4)
                if occ[max(0, ay - 1):ay + 2, max(0, ax - 1):ax + 2].max() >= 0 and (occ[max(0, ay - 1):ay + 2, max(0, ax - 1):ax + 2] != me).any() and occ[ay, ax] not in (-1, me): return
            occ[int(y), int(x)] = me; segs.append((x, y, max(1.0, wt * (1 - .4 * i / n_))))
        if dp == 0: return
        for s in ((-1, 1) if r.random() < .8 else (-1, 1, 0)):
            na = an + s * r.uniform(.36, .70); na += (-math.pi / 2 - na) * .10; grow(x, y, na, ln * r.uniform(.60, .84), wt * .57, dp - 1)
    H = ty - y0; grow(cx, ty + 1, -math.pi / 2, H * .42, max(wd, len(xs) * .74), reach)
    for s in (-1, 1): sy = ty - H * r.uniform(.24, .32); grow(cx, sy, -math.pi / 2 + s * r.uniform(.8, 1.0), H * .30, max(wd * .9, len(xs) * .34), reach - 1)
    lay = [Image.new('L', (w, h)) for _ in range(2)]; d1, d2 = (ImageDraw.Draw(q) for q in lay)
    for x, y, t in segs:
        if t < 1.5: d2.point((int(x), int(y)), fill=120); continue
        d1.ellipse([x - t / 2 - .8, y - t / 2 - .8, x + t / 2 + .8, y + t / 2 + .8], fill=255); d2.ellipse([x - t / 2, y - t / 2, x + t / 2, y + t / 2], fill=255)
    out, mid = np.asarray(lay[0]) > 0, np.asarray(lay[1]); low = wood & (np.arange(h)[:, None] > ty) & (lum(a) > 40)
    base = np.array(tint, 'float32') if tint is not None else np.median(a[low][:, :3], 0) * .86 + np.array((104, 82, 74)) * .14
    core = mid > 200; rs = np.random.RandomState(seed + 7); g_ = rs.rand(h, w) + np.roll(rs.rand(h, w), 1, 0) * .0; bark = .92 + .22 * (g_ > .80) - .20 * (g_ < .16)
    L1, L2, R1, R2 = (np.roll(core, k_, 1) for k_ in (1, 2, -1, -2)); sh_ = np.where(core & ~(L1 & L2), 1.24, np.where(core & ~(R1 & R2), .62, bark))
    b = np.zeros_like(a); b[out] = (*(base * .36), 255); b[mid > 0] = (*(base * .58), 255); b[core, :3] = np.minimum(255, base * sh_[..., None])[core]; b[core, 3] = 255
    bk = m & (o[..., 3] > 0) & (np.arange(h)[:, None] < h * .92); o[bk, :3] = (base * bark[..., None])[bk]
    s_ = (mid > 200) & ~dn(mid > 200) & (np.random.RandomState(seed).rand(h, w) < .75); b[s_, :3] = (240, 246, 254)
    u = b[..., 3] > 0; o[u] = b[u]; o[(np.arange(h)[:, None] > ty) & (np.arange(h)[:, None] < h * .84) & (xx[None, :] > w * .26)] = 0; return bits(o)
def roof(a, seed, frac, dark=30):                   # a tiled roof under snow: the tiles still show through, the trim stays
    h, w = a.shape[:2]; op = a[..., 3] > 90; s = a[..., :3].sum(-1) + 1; ch = a[..., :3] / s[..., None]; y = np.arange(h)[:, None]; reg = op & (y > h * .05) & (y < h * min(frac, .52) * .75) & (lum(a) > dark + 6)
    med = np.median(ch[reg], 0); m = op & ((np.abs(ch - med).sum(-1) < .085) if dark > 20 else (a[..., 2] > a[..., 0] * 1.05)) & (y < h * frac) & (lum(a) > (dark if dark > 20 else 8)); k_ = np.dstack([a[..., :3], np.where(m, 255, 0)]).astype('float32'); m = (bits(k_, 32)[..., 3] > 0) if dark > 20 else m; l = lum(a); lo, hi = np.percentile(l[m], [3, 97]); t = np.clip((l - lo) / max(1, hi - lo), 0, 1) * 100
    o = a.copy(); o[m, :3] = a[m, :3] * .16 + ramp(t, WHITE)[m] * .84
    nb = sum(np.roll(m, (dy, dx), (0, 1)).astype(int) for dy in (-2, -1, 0, 1, 2) for dx in (-2, -1, 0, 1, 2)); j = op & ~m & (nb >= 9) & (lum(a) < 95) & (y < h * frac)
    o[j, :3] = a[j, :3] * .30 + np.array((168, 186, 214)) * .70; return cap(o, seed, 3.5)

out = {}
def put(k, s, a): assert a.shape == pc(k).shape, k; out['%s:%s' % (s, k)] = Image.fromarray(a.clip(0, 255).astype('uint8'))
TREES = {'cl_oak1': AMBER, 'cl_oak2': GOLD, 'cl_oak3': RED, 'cl_oak4': RUST, 'cl_apple': GOLD, 'cl_apple2': AMBER, 'cl_apple3': AMBER, 'cl_plum': PLUM, 'cl_pear': GOLD, 'cl_cherry': RED, 'cl_cherry2': RED, 'a11_oak': AMBER, 'a11_birch': GOLD}
for i, (k, st) in enumerate(TREES.items()):
    a = pc(k); m = leaf(a)
    if 'cherry' in k:
        m2 = pink(a) & (np.arange(a.shape[0])[:, None] < a.shape[0] * .66); put(k, 's', recol(a.copy(), m2, LEAFY)); m = m | m2
    put(k, 'a', recol(a.copy(), m, st))
    fr = (a[..., 3] > 0) & ~m & (a[..., 0] > 120) & (a[..., 0] > a[..., 1] * 1.6) & (np.arange(a.shape[0])[:, None] < a.shape[0] * .6)      # last season's fruit
    if k == 'a11_oak':                     # the great oak keeps the moss and ivy on its trunk
        H_ = a.shape[0]; top = m.copy(); top[int(H_ * .54):] = False; b = bare(a, top, 47, 9.0, None, int(H_ * .60), 6); q = b[int(H_ * .60):]; q[:] = 0; b[int(H_ * .60):] = a[int(H_ * .60):]
        xx = np.abs(np.arange(a.shape[1]) - a.shape[1] * .5)
        for y in range(int(H_ * .46), int(H_ * .74)): b[y, xx > a.shape[1] * (.15 + max(0, y / H_ - .56) * .5)] *= (y < H_ * .60)
        t_ = np.zeros_like(top); yy_ = np.arange(H_)[:, None] / H_; t_ = (yy_ >= .47) & (yy_ < .60) & (xx[None, :] < a.shape[1] * np.interp(yy_, [.47, .60], [.03, .14])); t_ &= (a[..., 3] > 0); b[t_] = a[t_]; put(k, 'w', cap(bits(recol(b, m & (np.arange(H_)[:, None] >= H_ * .48) & (b[..., 3] > 0) & leaf(b), COLD)), 41, 1.6, 6))
    elif k == 'a11_birch': put(k, 'w', bare(a, m, 5, 2.6, (206, 200, 194), int(a.shape[0] * .60), 5))
    else: put(k, 'w', bare(a, m | fr, {'cl_pear': 71, 'cl_oak1': 63}.get(k, 40 + i), 3.2))
for i, k in enumerate(['cl_pineS', 'cl_pineT', 'cl_pineU', 'cl_pineM', 'cl_pine', 'cl_pine2', 'a11_pine']): a = pc(k); put(k, 'w', frost(a, leaf(a), .46))
for i, k in enumerate(['cl_hedgeH', 'cl_hedgeV']): a = pc(k); m = leaf(a); put(k, 'a', recol(a.copy(), m, OLIVE)); put(k, 'w', cap(frost(a, m, .34), i, 5))
for i, k in enumerate(['g_n_fibre0', 'g_n_fibre1', 'g_n_fibre2', 'g_n_bushbare', 'g_n_berry0', 'g_n_berry1', 'g_n_berry2', 'a11_bramble', 'sh_bush']):
    a = pc(k); m = leaf(a) | ((a[..., 3] > 0) & (a[..., 2] > a[..., 0] * 1.3) if k.startswith('g_n_berry') and k != 'g_n_berry0' else False); put(k, 'a', recol(a.copy(), m, [RUST, GOLD, OLIVE, AMBER, AMBER, RED, RUST, RUST, RUST][i])); put(k, 'w', cap(frost(a, m, .40) if m.sum() > 20 else a, i + 9, 3))
for i, k in enumerate(['a11_fern', 'a11_fern2', 'cl_tuft', 'cl_tuftg', 'a13_reedL', 'a13_reedS', 'g_n_reed', 'cl_tuftb', 'a11_flowers']):
    a = pc(k); m = leaf(a); put(k, 'a', recol(a.copy(), m, [AMBER, AMBER, OLIVE, OLIVE, STRAW, STRAW, STRAW, OLIVE, OLIVE][i])); b = recol(a.copy(), m, STRAW); put(k, 'w', cap(b, i + 30, 1.4, 5))
for i, k in enumerate(['a12_bed0', 'a12_bed1', 'a12_bed2', 'a12_bed3', 'a13_archW', 'a13_archR', 'a13_archS', 'a13_archT', 'a11_arch', 'a13_post', 'a11_stump', 'a11_log', 'a11_boulder', 'a11_sign', 'a11_post', 'g_n_pillar0', 'g_n_pillar1', 'g_n_pillar2', 'tm_hall', 'tm_keep0', 'tm_keep1', 'tm_keep2', 'tm_pil0', 'tm_pil1', 'tm_pil2', 'tm_pil3', 'tm_pil4', 'sh_pil0', 'sh_pil1', 'sh_pil3', 'sh_pil4']):
    a = pc(k); m = leaf(a); b = a.copy()
    if m.sum() > 12: put(k, 'a', recol(a.copy(), m, OLIVE)); b = recol(b, m, COLD)
    if k.startswith('a12_bed'):            # nothing's in flower: the beds are put to bed
        fl = (a[..., 3] > 0) & (np.arange(a.shape[0])[:, None] < a.shape[0] * .62) & (a[..., :3].max(-1) - a[..., :3].min(-1) > 70); b[fl, :3] = ramp(lum(a) / 2.55, WHITE)[fl]
    put(k, 'w', cap(b, i + 50, 8 if k == 'a11_boulder' else 3 if a.shape[0] < 90 else 4.5))
ROOFS = {'cl_hs5': .72, 'cl_hs6': .66, 'cl_hs7': .66, 'cl_hs8': .66, 'cl_hs9': .66, 'cl_hall': .62, 'cl_store': .47, 'cl_smith': .42, 'cl_hosp': .47, 'cl_house': .52, 'cl_barn': .62, 'cl_hut': .60, 'cl_hen': .52, 'cl_well': .48, 'tf_barn': .62, 'tf_coop': .62, 'tf_stable': .48, 'tf_silo': .42, 'ob_dome': .5}
for i, (k, f) in enumerate(ROOFS.items()):
    if k in at: put(k, 'w', roof(pc(k), i + 90, f, 30 if k[:3] != 'tf_' else 16))
CAPS = ['cl_lamp', 'cl_lampo', 'cl_bench', 'cl_stump', 'cl_boulder', 'cl_bigrock', 'cl_bigrock2', 'cl_rock', 'cl_rock2', 'cl_rockb', 'cl_rockb2', 'cl_log', 'cl_log1', 'cl_log2', 'cl_tgate', 'cl_signw', 'cl_signw2', 'cl_mailbox', 'cl_mailbox2', 'cl_post', 'cl_shrine', 'tf_mill', 'tf_mailbox', 'tf_board', 'tf_board2', 'tf_statue', 'tf_lamp', 'tf_lampo', 'tf_sign1', 'tf_sign2', 'tf_green', 'tf_fnt0', 'tf_fnt1', 'tf_fnt2', 'tf_fnt3', 'a12_hive0', 'a12_hive1', 'a12_hive2', 'a12_dock', 'a13_board', 'a13_log', 'a14_mailbox', 'a14_fsign', 'og_lamp', 'og_crane', 'og_stack', 'og_block', 'og_bstack', 'wk_bell', 'wk_board', 'wk_table', 'hr_gantry', 'pk_sacks', 'tm_lamp', 'na_firepit', 'cr_crate', 'cr_barrel', 'e2_rock1', 'e2_rock2', 'e2_rock3', 'fp_post', 'fp_rail', 'a4_bin', 'a4_chest', 'a10_atel', 'a9_stall', 'sw_pil', 'g_d_scare', 'g_d_coalcart']
for i, k in enumerate(CAPS):
    if k in at: a = pc(k); put(k, 'w', cap(a, i + 130, 8 if 'rock' in k or 'boulder' in k else 1.6 if min(a.shape[:2]) < 34 else 3.4, 3))
ICE = [(0, (120, 158, 190)), (40, (164, 198, 220)), (75, (200, 224, 238)), (100, (240, 248, 253))]
for k in ('cl_pool', 'cl_pool2'):          # the small ponds freeze over
    a = pc(k); w_ = (a[..., 3] > 0) & (a[..., 2] > a[..., 0] * 1.12) & (a[..., 1] > a[..., 0] * 1.1); b = recol(a.copy(), w_, ICE); rim = (a[..., 3] > 0) & ~w_; b = recol(b, rim, [(0, (120, 112, 104)), (60, (200, 208, 222)), (100, (244, 248, 254))]); put(k, 'w', b)
# pack them
W = 1024; x = y = rh = 0; place = {}
for k in sorted(out, key=lambda k: -out[k].height):
    im = out[k]
    if x + im.width > W: x = 0; y += rh + 1; rh = 0
    place[k] = (x, y); x += im.width + 1; rh = max(rh, im.height)
sh = Image.new('RGBA', (W, y + rh))
for k, (x, y) in place.items(): sh.paste(out[k], (x, y)); at[k] = {'f': 'seasons.png', 'r': [x, y, *out[k].size]}
sh.save(A + '/seasons.png'); json.dump(at, open(P, 'w'), separators=(',', ':')); print(len(out), 'pieces', sh.size)
if len(sys.argv) > 2: g = Image.new('RGB', sh.size, (120, 140, 150)); g.paste(sh, (0, 0), sh); g.save(sys.argv[2])
