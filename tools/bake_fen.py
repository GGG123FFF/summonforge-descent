#!/usr/bin/env python3
"""Bakes the Hollow Fen at full size (v3.4): art/fen_ground.png (_a autumn, _w winter), 2304x1600, and art/fen.png (fn_* pieces,
rects in art/atlas.json).   python3 -I tools/bake_fen.py project/art
ISLES and WALKS here = FE_ISLES and FE_WALKS in world_fen.gd: keep them in step. Everything's drawn at half size and doubled."""
import sys, json, math
import numpy as np
from PIL import Image
OUT = sys.argv[1]; W, H = 1152, 800
ISLES = [(2050, 820, 230, 140), (1500, 900, 250, 150), (1560, 420, 220, 130), (960, 1180, 270, 160), (1950, 1290, 230, 130), (900, 640, 250, 150), (400, 480, 230, 170), (420, 1200, 200, 130)]
WALKS = [(1880, 830, 1690, 870), (1520, 790, 1552, 510), (1350, 990, 1140, 1090), (2030, 920, 1980, 1200), (1290, 830, 1090, 710), (940, 1060, 905, 760), (730, 1190, 590, 1200), (700, 590, 600, 540), (412, 1100, 402, 620), (1760, 1300, 1190, 1210)]
yy, xx = np.mgrid[0:H, 0:W].astype('float32')
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2; g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC); return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0
hx = lambda s: np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s.split()], 'float32')
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16.0; TN = np.random.RandomState(3).rand(200000)
def tone(p, t): h, w = t.shape; b = np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w]; return p[np.clip(np.floor(t + .22 + b * .56), 0, 6).astype(int)]
def dn(m, n): o = np.zeros_like(m); o[n:] = m[:-n]; return o
def up(m, n): o = np.zeros_like(m); o[:-n] = m[n:]; return o
big = lambda a: np.repeat(np.repeat(a, 2, 0), 2, 1)
n1 = noise(W, H, 48, 5) * .6 + noise(W, H, 14, 6) * .3 + noise(W, H, 4, 7) * .1; n2 = noise(W, H, 30, 25) * .6 + noise(W, H, 9, 26) * .4; fine = noise(W, H, 2, 9); wob = (noise(W, H, 22, 11) - .5) * 26 + (noise(W, H, 7, 12) - .5) * 9
X, Y = xx * 2, yy * 2; d = np.full((H, W), 1e9, 'float32')
for x, y, rx, ry in ISLES: d = np.minimum(d, (np.hypot((X - x) / rx, (Y - y) / ry) - 1) * min(rx, ry))
def seg(ax, ay, bx, by):
    vx, vy = bx - ax, by - ay; L = math.hypot(vx, vy); u = ((X - ax) * vx + (Y - ay) * vy) / L; v = ((X - ax) * vy - (Y - ay) * vx) / L; return u, v, L
def path_d(p):
    o = np.full((H, W), 1e9, 'float32')
    for (ax, ay), (bx, by) in zip(p, p[1:]): u, v, L = seg(ax, ay, bx, by); o = np.minimum(o, np.hypot(np.where(u < 0, u, np.where(u > L, u - L, 0)), v))
    return o
PATHS = [[(2300, 830), (2050, 820), (1870, 830)], [(2050, 820), (2030, 930)], [(1700, 868), (1500, 900), (1350, 990)], [(1500, 900), (1520, 780)], [(1500, 900), (1280, 826)], [(1552, 520), (1560, 380)], [(1150, 1086), (960, 1180), (720, 1190)], [(960, 1180), (940, 1050)], [(1200, 1212), (960, 1180)], [(1980, 1190), (1950, 1290), (1750, 1300)], [(1100, 716), (900, 640), (690, 586)], [(905, 770), (900, 640)], [(610, 545), (400, 500), (402, 630)], [(600, 1200), (420, 1200), (412, 1090)]]
pd = np.minimum.reduce([path_d(p) for p in PATHS]) + (n2 - .5) * 16
entry = np.hypot(np.clip(2190 - X, 0, None), np.abs(Y - 830) * 1.0) - 62; d = np.minimum(d, entry)          # the way in runs off the east edge
land = d + wob < 0; edge = d + wob
PAL = {'': dict(turf=hx('0e1a18 182c22 24402a 345634 4a6e3c 6a8a4a 94aa62'), dark=hx('0c1416 14221e 1e3226 2c4630 3e5c3a 547446 748e58'), wat=hx('060c12 0a151c 0f2028 162d36 204048 34585c 5c8480'), peat=hx('120c0c 1e1612 30241a 463626 5e4a34 7a6246 9a8260'), weed=hx('16281a 20391f 304f24 47692c 628436 86a448 aec06a')),
       '_a': dict(turf=hx('1a1212 30201a 4a3220 6a4a28 8c6834 ae8a48 ceb06c'), dark=hx('140e10 241816 38261c 503822 6a4c2a 846436 a0804c'), wat=hx('080a10 0e131a 151d26 1f2b34 2e3e46 465a5c 76827c'), peat=hx('120c0c 1e1612 30241a 463626 5e4a34 7a6246 9a8260'), weed=hx('2a1c14 402a18 5e3e1c 7e5824 9c7630 bc9644 d8ba6c')),
       '_w': dict(turf=hx('5a6a84 7a8ea8 9cb0c8 bccce0 d8e4f0 ecf3fa ffffff'), dark=hx('46546c 62768e 8296ae a2b4ca c0d0e0 dae6f0 f0f6fc'), wat=hx('2c4258 3e5a72 54748c 6c8ea6 88a8be aac4d4 d4e4ee'), peat=hx('2a2a34 3c3e4a 545866 727886 9298a4 b2b8c2 d2d8e0'), weed=hx('7c92ac 96aac2 aebfd4 c4d2e2 d8e2ee e8eff7 f8fbfe'))}
WD = {'': hx('140e0c 241a14 3a2c20 54422e 70593e 8e7452 b09672'), '_w': hx('1c1a1e 322e30 4a4240 6a5e56 8c8278 c4ccd6 f2f7fd')}
r0 = np.random.RandomState(8); SPOTS = [(r0.randint(4, W - 6), r0.randint(4, H - 6), r0.rand()) for _ in range(5200)]
for sea in ('', '_a', '_w'):
    P = PAL[sea]; ice = sea == '_w'
    # the water: black where it's deep, browner at the banks, with weed lying on it in rafts
    t = 1.5 + (n1 - .5) * 2.2 + np.clip(1 - edge / 70.0, 0, 1) * 1.5 + np.sin((yy + n1 * 24) * .55) * .22; g = tone(P['wat'], t)
    wd = (n2 > .61) & (edge > 6) & (edge < 230) & (noise(W, H, 60, 44) > .45); g[wd] = tone(P['weed'], 1.8 + (fine - .5) * 2.6 + (n2 - .6) * 6)[wd]; g[dn(wd, 1) & ~wd & ~land] *= .72
    if ice:
        cr = np.abs(noise(W, H, 34, 51) - .5) < .008; g[cr & ~land] = P['wat'][6]
    # the bank: peat, cut back under the turf, with its foot in the water
    foot = dn(land, 7) & ~land; g[foot] = tone(P['peat'], 2.2 + (fine - .5) * 2 - (yy % 3 == 0) * .5)[foot]; e = dn(land, 9) & ~land & ~foot; g[e] *= .6; rim = dn(land, 8) & ~dn(land, 7) & ~land; g[rim] = P['wat'][5]
    side = (np.roll(land, 2, 1) | np.roll(land, -2, 1) | up(land, 2)) & ~land & ~foot; g[side] = P['peat'][1]
    # the turf, wet at the edges and in the low places
    t = 3.2 + (n1 - .5) * 3.0 + (fine - .5) * 1.2; tf = tone(P['turf'], t); wet = (edge > -16 - n2 * 14); tf[wet] = tone(P['dark'], t - .2)[wet]; low = n2 > .66; tf[low] = tone(P['weed'], t - .4)[low]; g[land] = tf[land]
    lip = land & ~dn(land, 1); g[lip] = P['turf'][5]
    pool = (noise(W, H, 13, 61) > .87) & (edge < -14) & (pd > 34); g[pool] = tone(P['wat'], 3.9 + (fine - .5))[pool]; q = dn(pool, 1) & ~pool & land; g[q] = P['turf'][5]; q = pool & ~dn(pool, 1); g[q] = P['peat'][1]
    # trodden peat
    pm = (pd < 21) & land; g[pm] = tone(P['peat'], 3.7 + (n1 - .5) * 2.0 + (fine - .5) * 1.6)[pm]; q = pm & ~dn(pm, 1); g[q] = P['peat'][1]; q = dn(pm, 1) & ~pm & land; g[q] = P['turf'][5]
    for i, (x, y, k) in enumerate(SPOTS):
        if land[y, x] and pd[y, x] > 26 and not pool[y, x]:
            if k < .45: h_ = 2 + int(k * 8); g[y - h_ if y > h_ else 0:y, x] = P['turf'][5 if i % 2 else 1]; g[y - 2:y, x + 1] = P['turf'][4]
            elif k > .90 and not ice: g[y:y + 1, x:x + 2] = [(226, 230, 220), (212, 178, 92), (150, 120, 176)][i % 3] if sea == '' else [(214, 120, 56), (176, 72, 44)][i % 2]
        elif not land[y, x] and edge[y, x] > 12 and k > .80 and not wd[y, x]: g[y, x:x + 3 + i % 5] = P['wat'][5 if not ice else 6]
    # boardwalks: planks on posts, no two the same length, and a few gone
    W_ = WD['_w' if ice else '']
    for si, w in enumerate(WALKS):
        u, v, L = seg(*w); k = np.floor(u / 10.0).astype(int); hl = 25 + (TN[(k + si * 97) % 9999] - .5) * 7; on = (u > -8) & (u < L + 8); pl = on & (np.abs(v) < hl); gone = TN[(k + si * 97 + 50) % 9999] > .95
        s = np.roll(np.roll(pl, 5, 0), 2, 1) & ~pl & ~land; g[s] *= .5
        t = 3.4 + (TN[(k + si * 31) % 9999] - .5) * 2.0 + (noise(W, H, 3, 70 + si) - .5) * 1.3; f = np.mod(u, 10.0); t = np.where(f < 1.8, .3, np.where(f < 3.6, t + 1.0, t)); t = np.where(np.abs(np.abs(v) - 17) < 1.4, t - 1.2, t); t = np.where(np.abs(v) > hl - 2.2, t - 1.0, t)
        m = pl & ~(gone & (np.abs(v) < hl) & (v > 4)); g[m] = tone(W_, t)[m]; q = pl & ~m; g[q] = P['wat'][1]
        ax, ay, bx, by = w; ex, ey = (bx - ax) / L, (by - ay) / L
        for j in range(int(L // 56) + 1):
            for sd in (-1, 1):
                px, py = (ax + ex * j * 56 + ey * sd * 27) / 2, (ay + ey * j * 56 - ex * sd * 27) / 2; x0, y0 = int(px) - 2, int(py) - 7
                if 4 < x0 < W - 6 and 8 < y0 < H - 12: g[y0:y0 + 10, x0:x0 + 4] = W_[2]; g[y0:y0 + 10, x0] = W_[1]; g[y0:y0 + 10, x0 + 2] = W_[4]; g[y0:y0 + 2, x0:x0 + 4] = W_[5]; g[y0 + 10, x0:x0 + 4] = W_[0]
    vg = np.clip(np.minimum(np.minimum(xx, yy), H - 1 - yy) / 60.0 + np.tile(B4, (H // 4, W // 4)) * .2, 0, 1); g *= (.62 + .38 * np.floor(vg * 5) / 5.0)[..., None]
    Image.fromarray(big(g).clip(0, 255).astype('uint8')).quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/fen_ground%s.png' % sea)

# ================================================================ pieces, at half size
spr = {}; ST = hx('10161a 1e2a2e 324348 4c6062 6c8280 94a89e c2d0bc'); MO = PAL['']['weed']; SL = hx('0c1018 161e2c 222e40 324258 465a72 62788e 8c9eae'); GL = hx('6a3c14 a8661e e09a30 ffc850 ffe28a fff4c8 ffffff')
def grid(w, h): y, x = np.mgrid[0:h, 0:w]; return x, y, noise(w, h, 2, w * 7 + h), noise(w, h, 5, w + h * 3)
def put(name, im, a, line=.42):
    ol = a & ~(up(a, 1) & dn(a, 1) & np.roll(a, 1, 1) & np.roll(a, -1, 1)); im = im.copy(); im[ol] *= line; o = np.dstack([im, a * 255.0]).clip(0, 255).astype('uint8'); spr[name] = Image.fromarray(o).resize((o.shape[1] * 2, o.shape[0] * 2), 0)
# a lamp post, none too straight
for lit in (0, 1):
    w, h = 26, 52; x, y, f, m = grid(w, h); im = np.zeros((h, w, 3), 'float32'); lean = (h - y) * .06; px = x - 8 - lean; po = (np.abs(px) < 1.9) & (y > 6) & (y < 51) | (np.abs(x - 8) < 4 - (y < 48)) & (y > 46) & (y < 51); im[po] = tone(WD[''], 3.8 - px * .8 + (f - .5) * 1.4)[po]
    arm = (np.abs(y - 9 - (x - 10) * .05) < 1.5) & (x > 8) & (x < 23) | (np.abs((x - 11) - (15 - y)) < 1.2) & (y > 9) & (y < 17) & (x > 9); im[arm] = tone(WD[''], 4.2 - (y - 8) * .7)[arm]; a = po | arm
    c = (np.abs(x - 20) < 1) & (y > 9) & (y < 14); im[c] = ST[2]; bx = (np.abs(x - 20) < 4) & (y >= 16) & (y < 25); cap = (np.abs(x - 20) < 5 - np.abs(y - 15) * 1.2) & (y >= 12) & (y < 16) | (np.abs(x - 20) < 5) & (y >= 25) & (y < 27); im[cap] = tone(ST, 3.2 - (x - 18) * .25)[cap]
    gl = bx & (np.abs(x - 20) < 3); im[bx] = ST[2]; im[gl] = tone(GL, 4.6 - np.hypot(x - 20, y - 21) * .75)[gl] if lit else tone(SL, 1.6 + (x < 19) * 1.2 + (f - .5))[gl]; a = a | c | bx | cap; mo = po & (y > 38) & (m > .5); im[mo] = tone(MO, 3 + (f - .5) * 2)[mo]; put('fn_lamp1' if lit else 'fn_lamp0', im, a)
# the lamp house: a round tower with a glass room at the top and a slate hat
for lit in (0, 1):
    w, h = 84, 146; x, y, f, m = grid(w, h); im = np.zeros((h, w, 3), 'float32'); cx = 41.5; hw = np.interp(y, [40, 44, 48, 140, 145], [23, 23, 19, 27, 30]); bd = (np.abs(x - cx) < hw) & (y >= 40) & (y < 146 - np.abs(x - cx) ** 2 * .006)
    cu = np.arcsin(np.clip((x - cx) / hw, -1, 1)); ry = ((y + np.abs(x - cx) ** 2 * .004) // 8).astype(int); q = (cu * 5.2 + (ry % 2) * .5); bk = np.floor(q).astype(int); t = 4.4 - (cu + .7) * 1.5 + (TN[(ry * 13 + bk * 7 + 900) % 9999] - .5) * 1.3 + (f - .5) * .9; t = np.where(np.mod(q, 1) < .10, t - 1.7, t); t = np.where((y + (np.abs(x - cx) ** 2 * .004).astype(int)) % 8 == 0, t - 1.7, t)
    im[bd] = tone(ST, t)[bd]; a = bd.copy(); mo = bd & (m + np.clip((y - 105) / 70.0, 0, 1) * .5 + np.clip((x - cx) / 60.0, -.2, .3) > .86); im[mo] = tone(MO, 2.8 - cu + (f - .5) * 2.4)[mo]
    led = (np.abs(x - cx) < 26) & (y >= 38) & (y < 43); im[led] = tone(ST, 4.8 - (y - 38) * .9 - cu)[led]; a |= led
    rm = (np.abs(x - cx) < 18) & (y >= 18) & (y < 38); im[rm] = SL[1]; bar = rm & (((x - 23) % 9 < 2) | (y == 27) | (y > 35)); pane = rm & ~bar; im[pane] = tone(GL, 5.2 - np.hypot((x - cx) / 1.5, y - 28) * .26)[pane] if lit else tone(SL, 1.5 + (np.mod(x + y, 13) < 4) * 1.4 + (f - .5))[pane]; im[bar] = ST[3]; a |= rm
    if not lit: hole = pane & (np.hypot(x - 30, y - 31) < 5); im[hole] = SL[0]
    rf = (np.abs(x - cx) < (y - 1) * 1.28) & (y >= 1) & (y < 19); t = 4.2 - (x - cx) / np.maximum(1, y) * 1.4 + (f - .5) - ((y % 5) == 0) * 1.8 - (((x + (y // 5) * 3) % 6) == 0) * .8; im[rf] = tone(SL, t)[rf]; a |= rf
    dr = (np.abs(x - cx) < 8) & (y >= 118) & (y < 145) | (np.hypot((x - cx) / 8.0, (y - 118) / 8.0) < 1); fr = ((np.abs(x - cx) < 11) & (y >= 118) & (y < 145) | (np.hypot((x - cx) / 11.0, (y - 118) / 11.0) < 1)) & ~dr; im[fr] = tone(ST, 4.8 - (x - cx) * .06 - ((y % 7) == 0) * 2)[fr]; im[dr] = tone(WD[''], 3.0 - ((x - 34) % 4 == 0) * 1.8 + (f - .5) * 1.2 - ((y == 124) | (y == 138)) * 2)[dr]; im[131:133, 46:48] = GL[2]
    for wy in (62, 92): wn = (np.abs(x - 34) < 3) & (np.abs(y - wy) < 5); im[wn] = tone(GL, 3.0 + (f - .5) * 2)[wn] if lit else SL[1]; s = (np.abs(x - 34) < 4) & (y == wy + 5); im[s] = ST[6]
    put('fn_house1' if lit else 'fn_house0', im, a)
# the sunken boat, keel up in the peat
w, h = 66, 26; x, y, f, m = grid(w, h); hull = (np.hypot((x - 33) / 32.0, (y - 20) / 18.0) < 1) & (y < 22 + np.sin(x * .5)); im = tone(WD[''], 4.6 - (y - 4) * .12 - np.abs(x - 24) * .03 + (f - .5) * 1.5 - (((y + (np.abs(x - 33) ** 2 * .012).astype(int)) % 4) == 0) * 1.6); k = hull & (np.abs(y - 3 - np.abs(x - 33) ** 2 * .013) < 1.2); im[k] = WD[''][6]; hl = np.hypot((x - 44) / 6.0, (y - 13) / 3.6) < 1; im[hl] = WD[''][0]; mo = hull & (m > .62); im[mo] = tone(MO, 3 + (f - .5) * 2)[mo]; put('fn_boat', im, hull)
# the leaning stone
w, h = 34, 56; x, y, f, m = grid(w, h); cx = 13 + (h - y) * .14; a = (np.abs(x - cx) < 9 - np.clip(10 - y, 0, 9) * .7 + (noise(w, h, 9, 77) - .5) * 4) & (y > 2) & (y < 54); im = tone(ST, 4.4 - (x - cx + 4) * .22 + (f - .5) * 1.4 + (m - .5) * 1.6); mo = a & (m + (y - 20) * .012 > .82); im[mo] = tone(MO, 3 + (f - .5) * 2)[mo]
for cx_, cy_ in ((14, 34), (18, 40), (12, 44), (20, 30)): c = np.hypot(x - cx_, y - cy_) < 1.7; im[c] = GL[3]
put('fn_stone', im, a)
# the punt: seaworthy, and as she was
for k_ in (0, 1):
    w, h = 74, 24; x, y, f, m = grid(w, h); a = (np.abs(x - 36.5) < 35 - np.clip(y - 10, 0, 20) * .9) & (y >= 5) & (y < 21); inn = (np.abs(x - 36.5) < 30) & (y >= 8) & (y < 14); im = tone(WD[''], 4.4 - (y - 5) * .16 + (f - .5) * 1.2 - ((y == 17)) * 1.6); im[inn] = tone(WD[''], 1.8 + (f - .5))[inn] if k_ else tone(PAL['']['wat'], 2.6 + (f - .5) * 2)[inn]
    for sx in (18, 54): s = (np.abs(x - sx) < 3) & (y >= 6) & (y < 14); im[s] = WD[''][5]
    tp = a & ~dn(a, 1); im[tp] = WD[''][6]
    if not k_: mo = a & (m > .56); im[mo] = tone(MO, 3 + (f - .5) * 2)[mo]
    put('fn_punt1' if k_ else 'fn_punt0', im, a)
sheet = Image.new('RGBA', (512, 640)); X_ = Y_ = sh = 0; rects = {}
for k, im in sorted(spr.items(), key=lambda t: -t[1].height):
    bb = im.getbbox(); im = im.crop((0, bb[1], im.width, bb[3]))
    if X_ + im.width + 2 > 512: X_, Y_, sh = 0, Y_ + sh + 2, 0
    sheet.paste(im, (X_, Y_)); rects[k] = [X_, Y_, im.width, im.height]; X_ += im.width + 2; sh = max(sh, im.height)
sheet.crop((0, 0, 512, Y_ + sh)).save(OUT + '/fen.png'); p = OUT + '/atlas.json'; at = json.load(open(p))
for k in [k for k, v in at.items() if v['f'] == 'fen.png']: del at[k]
for k, r in rects.items(): assert k not in at, k; at[k] = {'f': 'fen.png', 'r': r}
json.dump(at, open(p, 'w'), separators=(',', ':')); print(rects)
# one bank of mist, in six steps of alpha: drawn over itself, drifting
w, h = 160, 64; x, y, f, m = grid(w, h); v = np.clip(1 - np.hypot((x - 79.5) / 78.0, (y - 32) / 30.0) + (noise(w, h, 22, 5) - .5) * .7 + (noise(w, h, 9, 6) - .5) * .3, 0, 1); v = np.clip(v * 1.5, 0, 1) * np.clip((1 - np.hypot((x - 79.5) / 79.0, (y - 32) / 31.0)) * 5, 0, 1); q = np.floor(v * 6 + np.tile(B4, (h // 4, w // 4)) * .9) / 6.0
Image.fromarray(np.dstack([np.full((h, w), 206), np.full((h, w), 222), np.full((h, w), 216), (q * 255).clip(0, 255)]).astype('uint8')).resize((320, 128), 0).save(OUT + '/fen_mist.png')
