#!/usr/bin/env python3
"""Bakes the foot of the Mountain Pass as the farm sees it (v2.1): art/foothill.png, _a (autumn), _w (winter).
  python3 -I tools/bake_foothill.py <project/art>
Two walls of Craftland's own rock, the steps up through them and the top of the falls, 800 x 330, laid at FOOT_AT
(world_pass.gd). Clear above the hill and below the wall's foot, so the range and the lawn show through."""
import sys, random
import numpy as np
from PIL import Image
A = sys.argv[1]; lev = Image.open(A + '/cl_lev.png').convert('RGBA'); W, H = 800, 330
FOOT = 296
L1 = [(32, 240), (96, 216), (192, 184), (608, 208), (704, 240), (768, 999)]      # lip by column; 999 = nothing there
L2 = [(0, 999), (128, 112), (192, 80), (320, 56), (576, 80), (640, 112), (672, 999)]
F2 = 136; ST1 = 400; ST2 = 520; FALL = 250
cut = lambda im, x, y, w=32, h=32: im.crop((x, y, x + w, y + h))
lum = lambda a: a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
def ramp(l, st): return np.stack([np.interp(l, [s[0] for s in st], [s[1][k] for s in st]) for k in range(3)], -1)
def recol(im, green, rock):
    a = np.asarray(im).astype('float32').copy(); r, g, b = a[..., 0], a[..., 1], a[..., 2]; l = lum(a); gm = (g > r * 1.03) & (g > b)
    a[..., :3] = np.where(gm[..., None], ramp(l, green), ramp(l, rock)); return Image.fromarray(a.clip(0, 255).astype('uint8'))
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2
    g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC); return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0
def cols(t):
    o = np.full(W, 999.0, 'float32')
    for x, y in t: o[x:] = y
    return o
def paint(g, m, c, k=1.0): g[m, :3] = (g[m, :3] * (1 - k) + np.array(c) * k).astype('uint8')
def dn(m, n): o = np.zeros_like(m); o[n:] = m[:-n]; return o
yy, xx = np.mgrid[0:H, 0:W].astype('float32')
SNOW = [(30, (92, 112, 150)), (70, (150, 172, 206)), (100, (206, 220, 238)), (125, (232, 240, 249)), (170, (250, 252, 255))]
ROCK = [(0, (26, 20, 22)), (45, (68, 58, 54)), (90, (124, 110, 98)), (140, (178, 164, 146)), (200, (226, 214, 196))]
BACK = [(0, (28, 28, 34)), (45, (66, 64, 70)), (90, (116, 112, 112)), (140, (168, 164, 160)), (200, (214, 212, 208))]
GREEN = {'': [(30, (28, 62, 14)), (80, (56, 106, 18)), (120, (82, 138, 26)), (170, (134, 182, 52))], '_a': [(30, (52, 60, 14)), (80, (88, 98, 20)), (120, (116, 126, 28)), (170, (168, 170, 62))], '_w': SNOW}
def seg(ax, ay, bx, by):
    vx, vy = bx - ax, by - ay; t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / (vx * vx + vy * vy), 0, 1); return np.hypot(xx - ax - vx * t, yy - ay - vy * t)
l1, l2 = cols(L1), cols(L2); BACKL = np.interp(np.arange(W), [40, 100, 140, 660, 700, 760], [226, 176, F2 + 10, F2 + 10, 176, 226]).astype('float32')     # the lower turf's back edge, past the upper wall's ends
grass = [cut(lev, x, y) for x in (64, 96) for y in (64, 96)]; speck = [cut(lev, 1216 + 32 * i, 896 + 32 * j) for i in range(10) for j in range(8)]
wat = [cut(lev, 128 * i + 32 * a, 1888 + 32 * b) for i in range(4) for a in (1, 2) for b in (0, 1)]
def wall(im, blk, l, foot, rnd):
    for x in range(0, W, 32):
        t = int(l[x])
        if t > 900: continue
        lo = l[x - 1] > 900 if x else True; hi = l[min(W - 1, x + 32)] > 900
        c = 0 if lo else (160 if hi else 32 * rnd.randrange(1, 5)); i = c if lo or hi else 32 * (1 + (x // 32) % 4)
        y = t + 32; im.paste(cut(blk, c, 192), (x, t), cut(blk, c, 192))
        while y < foot - 32: p = cut(blk, i, 224); im.paste(p, (x, y), p); y += 32
        p = cut(blk, i, 256); q = cut(blk, i, 224, 32, max(1, foot - 32 - (y - 32)))
        im.paste(p, (x, foot - 32), p); p = cut(blk, c, 160); im.paste(p, (x, t - 32), p)
def bake(sea):
    gr = GREEN[sea]; r = random.Random(2); turf = Image.new('RGBA', (W, H))
    for y in range(0, H, 32):
        for x in range(0, W, 32): turf.paste(recol(r.choice(grass * 6 + (speck if sea != '_w' else [])), gr, ROCK), (x, y))
    turf = np.asarray(turf).copy(); n = noise(W, H, 40, 5); paint(turf, n > 0.62, gr[1][1], 0.22)
    im = Image.new('RGBA', (W, H)); rnd = random.Random(7)
    def shelf(l, up_, k):                                                        # turf behind a lip, with a crumbled back edge
        top = l - up_ + noise(W, 8, 30, 3 + k)[0] * 22 + noise(W, 8, 9, 6 + k)[0] * 7; ok = l < 900
        inset = np.ones(W, bool)
        m = ok[None, :] & (yy >= (top // 2 * 2)[None, :]) & (yy < l[None, :] + 4) & inset[None, :]; t = turf.copy(); t[~m] = 0
        paint(t, m & ~dn(m, 3), gr[2][1], 0.8); im.alpha_composite(Image.fromarray(t))
    def shade(m, k):
        g = np.asarray(im).copy(); paint(g, m & (g[..., 3] > 0), (24, 26, 40), k); return Image.fromarray(g)
    shelf(l2, 26, 0); wall(im, recol(cut(lev, 0, 0, 192, 288), gr, BACK), l2, F2, rnd)
    g = np.asarray(im).copy(); m = (g[..., 3] > 0)                                # the upper wall sits back in the air
    paint(g, m, (176, 196, 214), 0.16); im = Image.fromarray(g)
    # the middle shelf runs right up under the upper wall
    m = (l1 < 900)[None, :] & (yy < l1[None, :] + 4) & (yy >= np.where(l2 < 900, F2 - 2, BACKL - 20)[None, :]); t = turf.copy(); t[~m] = 0; im.alpha_composite(Image.fromarray(t))
    for i in range(8): im = shade((l2 < 900)[None, :] & (yy >= F2 + 2 * i) & (yy < F2 + 2 * i + 2), 0.36 * (1 - i / 8))
    g = np.asarray(im).copy()
    # the falls, over the upper wall into a pool among the rocks
    ft = int(l2[FALL]) - 10; wm = (np.abs(xx - FALL) < 17 + (noise(W, H, 18, 14) * 4 - 2)) & (yy >= ft) & (yy < F2 + 8)
    pool = ((xx - FALL) / 52) ** 2 + ((yy - F2 - 12) / 13) ** 2 < 1; w = Image.new('RGBA', (W, H)); r2 = random.Random(4)
    for y in range(0, H, 32):
        for x in range(0, W, 32): w.paste(r2.choice(wat), (x, y))
    c = ramp(lum(np.asarray(w).astype('float32')), [(50, (52, 104, 138)), (85, (92, 158, 184)), (120, (210, 236, 244))]).astype('uint8')
    g[pool, :3] = c[pool]; g[pool, 3] = 255; paint(g, pool & ~dn(pool, 3), (40, 48, 60), 0.8)
    st = np.repeat(np.random.RandomState(3).rand(H // 10 + 1, W // 2 + 1), 2, 1)[:, :W]; st = np.repeat(st, 10, 0)[:H]
    g[wm, 3] = 255; paint(g, wm, (118, 178, 204)); paint(g, wm & (st > 0.55), (164, 210, 226)); paint(g, wm & (st > 0.84), (224, 242, 248)); paint(g, wm & ~np.roll(wm, 2, 1), (214, 236, 244), .8); paint(g, wm & ~np.roll(wm, -2, 1), (72, 122, 152), .8)
    fo = ((xx - FALL) / 28) ** 2 + ((yy - F2 - 8) / 7) ** 2 < 0.6 + noise(W, H, 6, 21) * 0.8; paint(g, fo, (236, 246, 250), 0.9); im = Image.fromarray(g)
    # upper steps, then the lower wall and the broad steps through it
    def steps(cx, w_, t, foot, k):
        R = BACK if k else ROCK; s = recol(cut(lev, 640, 1008, 128, 110), SNOW, [(0, R[1][1]), (60, R[2][1]), (120, R[3][1]), (170, R[4][1])]); h = foot - t + 14
        o = Image.new('RGBA', (128, h)); y = 0
        while y < h: o.paste(s.crop((0, 0 if y == 0 else 32, 128, 110)), (0, y)); y += 66 if y == 0 else 78
        o = o.crop((64 - w_ // 2, 0, 64 + w_ // 2, h)); im.paste(o, (cx - w_ // 2, t - 8)); g = np.asarray(im).copy()
        for ex in (cx - w_ // 2 - 7, cx + w_ // 2 - 1):
            m = (xx >= ex) & (xx < ex + 8) & (yy >= t - 12) & (yy < foot + 6); g[m, 3] = 255; paint(g, m, R[1][1]); paint(g, m & (xx >= ex + 1) & (xx < ex + 4), R[3][1])
            if sea == '_w': paint(g, m & (yy < t - 6), (240, 246, 252))
        return Image.fromarray(g)
    im = steps(ST2, 80, int(l2[ST2]), F2, 1)
    wall(im, recol(cut(lev, 0, 0, 192, 288), gr, ROCK), l1, FOOT, rnd)
    # the turf's back edge crumbles away wherever there's only air behind it
    g = np.asarray(im).copy(); e = noise(W, 8, 26, 31)[0] * 20 + noise(W, 8, 7, 32)[0] * 7; top = np.where(l2 < 900, l2, l1) - 4 - e
    m = (yy < (top // 2 * 2)[None, :]) & (np.abs(xx - ST2) > 50); g[m] = 0; g[dn(m, 2) & ~m & (g[..., 3] > 0), :3] = gr[3][1] if sea == '_w' else gr[2][1]; im = Image.fromarray(g)
    # the way between the two flights
    g = np.asarray(im).copy(); d = np.minimum(np.minimum(seg(ST1, 200, ST1 + 10, 168), seg(ST1 + 10, 168, ST2 - 20, 152)), seg(ST2 - 20, 152, ST2, 128)); d2 = d + noise(W, H, 14, 8) * 8 - 4
    q = (d2 < 10) & (g[..., 3] > 0) & (yy >= F2) & (yy < l1[None, :] - 7 + 12 * (np.abs(xx - ST1) < 60)); paint(g, q, (200, 156, 96)); paint(g, q & (noise(W, H, 6, 12) > 0.66), (182, 138, 80)); paint(g, q & ~dn(q, 2), (150, 110, 62), 0.6)
    im = Image.fromarray(g)
    g = np.asarray(im).copy()
    for l, f in ((l1, FOOT), (l2, F2)):
        for x in range(1, W):
            if l[x] != l[x - 1] and max(l[x], l[x - 1]) < 900:
                m = (yy >= min(l[x], l[x - 1])) & (yy < f) & ((xx >= x) & (xx < x + 6) if l[x] > l[x - 1] else (xx >= x - 6) & (xx < x))
                if f == F2: m &= yy < l1[None, :] - 30
                paint(g, m & (g[..., 3] > 0), (24, 24, 34), 0.45)
    for i in range(12):                                                          # the wall's shadow on the lawn: clear ink, not paint
        m = (l1 < 900)[None, :] & (yy >= FOOT + 2 * i) & (yy < FOOT + 2 * i + 2) & (g[..., 3] < 8); g[m] = (18, 22, 34, 0); g[m, 3] = (108 * (1 - i / 12) * np.clip(np.minimum(xx - 32, 768 - xx) / 40, 0, 1))[m].astype('uint8')
    im = Image.fromarray(g); im = steps(ST1, 128, int(l1[ST1]), FOOT, 0); im.save(A + '/foothill%s.png' % sea)
for s in ('', '_a', '_w'): bake(s)

# the grass fringe that softens every dirt road, again in snow (n + its name): cl_ground.png's edge pieces, recoloured
import json
p = A + '/atlas.json'; at = json.load(open(p)); im = Image.open(A + '/cl_ground.png').convert('RGBA').crop((0, 64, 128, 256))
a = np.asarray(im).astype('float32').copy(); a[..., :3] = ramp(lum(a), [(30, (150, 168, 184)), (80, (204, 218, 224)), (120, (224, 234, 236)), (170, (240, 246, 250))])
Image.fromarray(a.clip(0, 255).astype('uint8')).save(A + '/snow_edges.png')
for k in [k for k, v in at.items() if v['f'] == 'snow_edges.png']: del at[k]
for k, v in list(at.items()):
    if v['f'] == 'cl_ground.png' and k[:2] in ('gT', 'gB', 'gL', 'gR', 'gc', 'gd') and 64 <= v['r'][1] < 256: at['n' + k] = {'f': 'snow_edges.png', 'r': [v['r'][0], v['r'][1] - 64] + v['r'][2:]}
json.dump(at, open(p, 'w'), separators=(',', ':'))
# and the farm terrace's turf lip under snow
at = json.load(open(p)); ks = [k for k in at if k in ('cfL0', 'cfR0') or k.startswith('cfM0_')]; o = Image.new('RGBA', (32 * len(ks), 32))
for i, k in enumerate(ks):
    x, y, w_, h_ = at[k]['r']; t = np.asarray(Image.open(A + '/' + at[k]['f']).convert('RGBA').crop((x, y, x + w_, y + h_))).astype('float32').copy(); r, g, b = t[..., 0], t[..., 1], t[..., 2]
    m = (g > r * 1.03) & (g > b); t[..., :3] = np.where(m[..., None], ramp(lum(t), [(30, (120, 142, 168)), (80, (204, 218, 224)), (120, (224, 234, 236)), (170, (246, 250, 252))]), t[..., :3])
    o.paste(Image.fromarray(t.clip(0, 255).astype('uint8')), (32 * i, 0)); at['n' + k] = {'f': 'snow_cliff.png', 'r': [32 * i, 0, w_, h_]}
o.save(A + '/snow_cliff.png'); json.dump(at, open(p, 'w'), separators=(',', ':'))
