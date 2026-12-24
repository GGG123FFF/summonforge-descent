#!/usr/bin/env python3
"""The Underwood and the hidden vale (v3.5): art/under_ground.png (2560x1920), art/vale_ground.png (1600x1216), and art/under.png
(uw_* pieces and item icons, the Long Acre's sluice and gate; rects in art/atlas.json).
  python3 -I tools/bake_under.py project/art
ROOMS and WAYS = UW_ROOMS and UW_WAYS in world_under.gd; the vale's shape = vl_d in world_acre.gd. Half size, doubled."""
import sys, json, math
import numpy as np
from PIL import Image
OUT = sys.argv[1]
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2; g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC); return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0
hx = lambda s: np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s.split()], 'float32')
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16.0; TN = np.random.RandomState(3).rand(200000)
def tone(p, t): h, w = t.shape; b = np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w]; return p[np.clip(np.floor(t + .22 + b * .56), 0, 6).astype(int)]
def dn(m, n): o = np.zeros_like(m); o[n:] = m[:-n]; return o
def up(m, n): o = np.zeros_like(m); o[:-n] = m[n:]; return o
big = lambda a: np.repeat(np.repeat(a, 2, 0), 2, 1)
def save(g, n): Image.fromarray(big(g).clip(0, 255).astype('uint8')).quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/' + n)
def segd(X, Y, a, b):
    vx, vy = b[0] - a[0], b[1] - a[1]; u = np.clip(((X - a[0]) * vx + (Y - a[1]) * vy) / (vx * vx + vy * vy), 0, 1); return np.hypot(X - a[0] - vx * u, Y - a[1] - vy * u)
# ================================================================ the Underwood
W, H = 1280, 960; yy, xx = np.mgrid[0:H, 0:W].astype('float32'); X, Y = xx * 2, yy * 2
ROOMS = [(2180, 400, 250, 160), (1500, 660, 420, 250), (2130, 1010, 270, 180), (690, 440, 330, 200), (1500, 1400, 390, 230), (770, 1080, 300, 210), (340, 1620, 230, 150), (2250, 1600, 200, 140)]
WAYS = [(2000, 480, 1800, 580, 54), (1160, 560, 960, 480, 54), (1800, 800, 1960, 920, 50), (2060, 1140, 1800, 1300, 50), (1180, 1320, 1000, 1200, 54), (700, 600, 740, 920, 50), (620, 1240, 440, 1520, 50)]
n1 = noise(W, H, 48, 5) * .6 + noise(W, H, 14, 6) * .3 + noise(W, H, 4, 7) * .1; n2 = noise(W, H, 30, 25) * .6 + noise(W, H, 9, 26) * .4; fine = noise(W, H, 2, 9); wob = (noise(W, H, 24, 11) - .5) * 20 + (noise(W, H, 8, 12) - .5) * 8
d = np.full((H, W), 1e9, 'float32')
for x, y, rx, ry in ROOMS: d = np.minimum(d, (np.hypot((X - x) / rx, (Y - y) / ry) - 1) * min(rx, ry))
for ax, ay, bx, by, r in WAYS: d = np.minimum(d, segd(X, Y, (ax, ay), (bx, by)) - r)
fl = d + wob < 0; edge = d + wob
LOAM = hx('0e0a14 1a1220 281c2c 3a2a38 503c48 6c5458 8c7268'); ROCK = hx('08060e 120e1c 1e182c 2c243e 3e3454 564a6e 766a8c'); GLO = hx('0c2a34 124450 1a6a70 2a968e 54c4a8 9ae8c4 e0fff0'); INK = hx('080a18 0c1228 121e3e 1a2e58 284676 4270a0 86b6d8')
g = tone(ROCK, .5 + (n1 - .5) * 1.4 + np.clip(1 - edge / 120.0, 0, 1) * .9)
# out in the dark: more of them, a long way off, and the odd one lit
r1 = np.random.RandomState(21); far = []
fz = noise(W, H, 170, 33)
for _ in range(700):
    x, y, s_ = r1.randint(20, W - 20), r1.randint(40, H - 6), .6 + r1.rand() * 1.5; cw, ch, sh = 16 * s_, 9 * s_, 20 * s_
    if fz[y, x] < .47: continue
    if d[max(0, int(y - sh - ch)):y + 4, max(0, int(x - cw)):int(x + cw)].min() < 56 or any(abs(x - a) < 30 * max(s_, c) and abs(y - b) < 34 * max(s_, c) for a, b, c in far): continue
    far.append((x, y, s_))
for x, y, s_ in sorted(far, key=lambda q: q[1]):
    cw, ch, sh = 16 * s_, 9 * s_, 20 * s_; st = (np.abs(xx - x) < 2.2 * s_) & (yy > y - sh) & (yy <= y); g[st] = ROCK[2]; cp = (np.hypot((xx - x) / cw, (yy - (y - sh)) / ch) < 1) & (yy <= y - sh + 1); g[cp] = np.where((yy < y - sh - ch * .55 + np.abs(xx - x) * .3)[..., None], ROCK[4], ROCK[3])[cp]
    if (x * 7 + y) % 3 == 0:
        hu = [GLO[2], hx('6a3a6e')[0], hx('7a5a2c')[0]][(x + y) % 3]; rm = cp & (yy >= y - sh - 1); g[rm] = hu; q = cp & (yy <= y - sh - ch * .86); g[q] = hu * .7
FACE = 24                                     # the wall you see: earth in courses, with roots hanging out of it
f_ = np.zeros((H, W), 'float32'); face = np.zeros((H, W), bool)
for k in range(FACE, 0, -1): m = up(fl, k) & ~fl; face |= m; f_[m] = k
t = 1.5 + f_ / FACE * 2.4 + (n1 - .5) * 1.6 + (fine - .5) * 1.1 - (np.mod(f_ + np.floor(noise(W, H, 20, 41) * 6), 8) < 1.2) * 1.2; g[face] = tone(LOAM, t)[face]
rt = face & (np.mod(xx + np.floor(np.sin(yy * .35 + n2 * 9) * 2.4), 23) < 1.6 + TN[(xx // 23).astype(int) + 70]) & (f_ > 3 + TN[(xx // 23).astype(int) + 500] * 14); g[rt] = LOAM[5]; q = np.roll(rt, 1, 1) & face & ~rt; g[q] = LOAM[1]
lip = face & (f_ >= FACE - 1); g[lip] = ROCK[5]; g[face & (f_ < 2)] *= .55
LIP = 13                                      # and the near side: the floor's cut edge, going down into nothing, with roots out of it
l_ = np.zeros((H, W), 'float32')
for k in range(LIP, 0, -1): l_[dn(fl, k) & ~fl & ~face] = k
lp = l_ > 0; g[lp] = tone(LOAM, 5.0 - l_ / LIP * 5.4 + (fine - .5) * 1.2 + (n1 - .5))[lp]; q = lp & (l_ <= 1); g[q] = LOAM[6]
rt = (np.mod(xx * 7 + np.floor(n2 * 40), 29) < 2) & (np.roll(lp, 3, 0) | np.roll(lp, 6, 0) | lp) & ~fl & ~face; g[rt] = LOAM[3]
t = 3.0 + (n1 - .5) * 2.8 + (fine - .5) * 1.2 - np.clip(1 + edge / 26.0, 0, 1) * 1.3; g[fl] = tone(LOAM, t)[fl]
moss = fl & (n2 > .60); g[moss] = tone(GLO, 1.2 + (n2 - .6) * 7 + (fine - .5) * 1.6)[moss]
# threads: they run under everything, and join it all up
th = np.abs(noise(W, H, 40, 51) - .5) < .010; th |= np.abs(noise(W, H, 26, 52) - .52) < .010; g[th & fl] = GLO[4]; q = (np.roll(th, 1, 0) | np.roll(th, 1, 1)) & ~th & fl; g[q] = g[q] * .5 + GLO[2] * .5
pd = np.minimum.reduce([segd(X, Y, a, b) for a, b in (((2180, 300), (2180, 400)), ((2180, 400), (1500, 660)), ((1500, 660), (690, 440)), ((1500, 660), (2130, 1010)), ((2130, 1010), (1500, 1400)), ((1500, 1400), (770, 1080)), ((690, 440), (770, 1080)), ((770, 1080), (340, 1620)))]) + (n2 - .5) * 30
pm = fl & (pd < 24); g[pm] = tone(LOAM, 4.0 + (n1 - .5) * 1.8 + (fine - .5) * 1.4)[pm]
e = np.hypot((X - 640) / 150, (Y - 420) / 62) + (n2 - .5) * .16; m = (e < 1) & fl; g[m] = tone(INK, 1.6 + (n1 - .5) * 2 + np.sin(yy * .6 + n1 * 20) * .3 + (e < .5) * .8)[m]; q = (e >= 1) & (e < 1.07) & fl; g[q] = LOAM[1]; q = m & (e > .95); g[q] = INK[5]
r0 = np.random.RandomState(8)
for _ in range(3600):
    x, y = r0.randint(4, W - 6), r0.randint(6, H - 6); k = r0.rand()
    if not fl[y, x] or pd[y, x] < 30 or e[y, x] < 1.1: continue
    if k < .3: g[y:y + 1, x:x + 2] = LOAM[5]
    elif k < .42: g[y - 2:y, x] = GLO[4]; g[y - 3, x - 1:x + 2] = GLO[5]
    elif k < .46: g[y - 3:y, x:x + 2] = (214, 196, 176); g[y - 5:y - 3, x - 2:x + 4] = [(196, 90, 84), (208, 150, 84), (128, 110, 190)][_ % 3]; g[y - 5, x - 1:x + 1] = (250, 226, 206)
save(g, 'under_ground.png')
# ================================================================ the vale: a meadow with a wall of rock all round it
W, H = 800, 608; yy, xx = np.mgrid[0:H, 0:W].astype('float32'); X, Y = xx * 2, yy * 2
n1 = noise(W, H, 48, 105) * .6 + noise(W, H, 14, 106) * .3 + noise(W, H, 4, 107) * .1; n2 = noise(W, H, 30, 125) * .6 + noise(W, H, 9, 126) * .4; fine = noise(W, H, 2, 109); wob = (noise(W, H, 26, 111) - .5) * 16 + (noise(W, H, 8, 112) - .5) * 7
u, v = np.abs(X - 800) / 640, np.abs(Y - 640) / 440; d = ((u ** 4 + v ** 4) ** .25 - 1) * 440
d = np.minimum(d, np.maximum(np.abs(X - 1320) - 46, np.abs(Y - 1080) - 100))
fl = d + wob < 0; edge = d + wob
GR = hx('2c5226 3e6c2c 548836 6ca240 86b850 a4cc68 cce490'); RK = hx('20202c 32343e 4a4c54 66686a 86867e a8a694 ccc8b0'); WD = hx('0e1a14 12231a 172c1f 1d3725 24432b 2d5231 3c663a')
t = 2.4 + (n1 - .5) * 2.6 + (fine - .5) * 1.2; g = tone(WD, t)
lf = noise(W, H, 3, 131) > .74; g[lf] = tone(WD, t + 1.6)[lf]
F = 46; f_ = np.zeros((H, W), 'float32'); face = np.zeros((H, W), bool)
for k in range(F, 0, -1): m = up(fl, k) & ~fl; face |= m; f_[m] = k
cr = np.mod(xx + np.floor(np.sin(yy * .16 + n2 * 10) * 4) + (f_ // 15) * 9, 21 + 6 * np.floor(noise(W, H, 60, 133) * 2)); t = 2.2 + f_ / F * 2.2 + (n1 - .5) * 1.6 + (fine - .5) * .9 - (cr < 1.6) * 1.8 + ((cr > 1.6) & (cr < 4)) * .8 - (np.mod(f_, 15) < 1.4) * 1.3
g[face] = tone(RK, t)[face]; iv = face & (n2 > .60); g[iv] = tone(GR, 1.6 + (fine - .5) * 2.4 + f_ / F)[iv]; top = face & (f_ >= F - 3); g[top] = tone(GR, 4.4 + (fine - .5) * 2)[top]; g[face & (f_ < 3)] *= .6
e_ = np.zeros((H, W), 'float32'); SW = 15         # the sides and the near edge: the top of the wall, looking down on it
for k in range(SW, 1, -1): e_[(np.roll(fl, k, 1) | np.roll(fl, -k, 1) | dn(fl, k) | (np.roll(dn(fl, int(k * .7)), int(k * .7), 1) | np.roll(dn(fl, int(k * .7)), -int(k * .7), 1))) & ~fl & ~face] = k
side = e_ > 0; ck = noise(W, H, 13, 151); ck = (np.abs(ck - .5) < .018) | (np.mod(np.arctan2(Y - 640, X - 800) * 74 + n2 * 5, 11) < .8)
t = 4.3 - np.abs(e_ - 6) * .16 + (n1 - .5) * 2.0 + (fine - .5) * 1.2 - ck * 2.0; g[side] = tone(RK, t)[side]; q = side & (e_ <= 2); g[q] = RK[1]; q = side & (e_ >= SW - 1); g[q] = RK[1]
mo = side & (n2 > .56); g[mo] = tone(GR, 1.4 + (fine - .5) * 2.4 + (e_ < 8))[mo]
t = 3.1 + (n1 - .5) * 1.5 + (fine - .5) * .9; g[fl] = tone(GR, t)[fl]; sh = fl & (dn(~fl, 6)); g[sh] *= .74
# the fall comes down the back wall into a pool, and the pool goes nowhere anybody's ever found
P = (330, 330); e = np.hypot((X - P[0]) / 150, (Y - P[1]) / 76) + (n2 - .5) * .14; WA = hx('123a52 1a5470 24708c 3490a4 58b0ba 94d4d2 e4fbf4'); m = (e < 1) & fl; g[m] = tone(WA, 2.0 + e * 1.3 + (n1 - .5) * 1.8)[m]; q = (e >= 1) & (e < 1.08) & fl; g[q] = GR[0]; q = m & (e > .93); g[q] = WA[6]
fm = (np.abs(X - 330 - np.sin(yy * .1) * 4) < 30) & (Y > 130) & (Y < 292) & (face | fl | (edge < 120)); g[fm] = tone(WA, 3.9 + np.sin(xx * 1.7) * 1.1 + (noise(W, H, 6, 141) - .5) * 1.8)[fm]
pd = np.minimum.reduce([segd(X, Y, a, b) for a, b in (((1320, 1180), (1320, 1010)), ((1320, 1010), (1296, 940)), ((1296, 940), (500, 940)), ((500, 940), (440, 440)))]) + (n2 - .5) * 16
SO = hx('4a3420 664a2c 84643c a07e50 b89664 ceb07e e2cc9e'); pm = fl & (pd < 20); g[pm] = tone(SO, 3.4 + (n1 - .5) * 2 + (fine - .5) * 1.2)[pm]
IN = (np.abs(X - 832) < 330) & (np.abs(Y - 636) < 286)
for _ in range(5200):
    x, y = r0.randint(4, W - 6), r0.randint(6, H - 6); k = r0.rand()
    if not fl[y, x] or pd[y, x] < 26 or e[y, x] < 1.15: continue
    if k < .4: g[y - 2:y, x] = GR[1]; g[y - 3:y - 1, x + 1] = GR[5]
    elif k < (.62 if not IN[y, x] else .43): c = [(255, 246, 236), (246, 186, 206), (250, 220, 110), (170, 150, 226)][_ % 4]; g[y - 1:y + 1, x - 1:x + 1] = c; g[y + 1, x] = GR[1]
save(g, 'vale_ground.png')

# ================================================================ pieces
spr = {}
def grid(w, h): y, x = np.mgrid[0:h, 0:w]; return x.astype('float32'), y.astype('float32'), noise(w, h, 2, w * 7 + h), noise(w, h, 5, w + h * 3)
def put(name, im, a, line=.40):
    ol = a & ~(up(a, 1) & dn(a, 1) & np.roll(a, 1, 1) & np.roll(a, -1, 1)); im = im.copy(); im[ol] *= line; o = np.dstack([im, a * 255.0]).clip(0, 255).astype('uint8'); spr[name] = Image.fromarray(o).resize((o.shape[1] * 2, o.shape[0] * 2), 0)
ST = hx('4a3c3c 7a6658 a8947e ccbca0 e6dcc4 f6f0e0 fffdf4')
CAPS = {'pale': hx('5a4c50 8a7670 b8a28e dac8ae efe2cc fbf5e8 ffffff'), 'velvet': hx('3a1420 641c2c 942c38 c24a48 de7860 f2aa84 ffdcb8'), 'ink': hx('10122c 1c2250 2c3a7c 445aa8 6c88cc a4bce8 e4f0ff'), 'moon': hx('0c3a40 146060 1e8c82 3cbca2 7ce0c0 bcf6dc f4fff8'), 'gold': hx('5a2c10 8c4a16 bc7020 e09a34 f4c25a ffe294 fff8d8'), 'heart': hx('341030 581a4c 86286a b8448a de74a8 f6aac8 ffe2ec')}
def shroom(im, a, cx, by, cw, ch, sw, sh, pal, spots=0, gill=True, seed=1):
    """one mushroom: cap cw x ch on a stem sw x sh, its foot at (cx, by)"""
    h, w = a.shape; x, y, f, m = grid(w, h); ty = by - sh
    st = (np.abs(x - cx) < sw / 2 + np.clip((y - by + 4) * .4, 0, 2)) & (y >= ty - 1) & (y <= by); im[st] = tone(ST, 4.2 - (x - cx) / sw * 3 + (f - .5) - np.clip((ty + 4 - y) * .6, 0, 2))[st]; a |= st
    e_ = np.hypot((x - cx) / (cw / 2), (y - ty) / ch); cap = (e_ < 1) & (y <= ty + ch * .16); t = 4.6 - (x - cx) / cw * 2.4 - (y - ty + ch) / ch * 1.5 + (f - .5) * .8; im[cap] = tone(pal, t)[cap]; a |= cap
    if gill: gl = (np.hypot((x - cx) / (cw / 2 - .6), (y - ty) / (ch * .30)) < 1) & (y > ty - 1); im[gl] = tone(ST, 2.2 - (np.mod(x, 3) < 1) * 1.2 + (y - ty) * .12)[gl]; a |= gl
    r = np.random.RandomState(seed)
    for _ in range(spots): ax, ay = cx + (r.rand() - .5) * cw * .72, ty - ch * (.2 + r.rand() * .6); s = (np.hypot((x - ax), (y - ay) * 1.3) < 1 + r.rand() * cw * .05) & cap; im[s] = pal[6]
    o = cap & ~dn(cap, 1); im[o] = pal[5]
# the four you cut, each a clump, and what's left when you have
for k, pal, sp in (('pale', 'pale', 0), ('velvet', 'velvet', 5), ('ink', 'ink', 0), ('moon', 'moon', 7)):
    w, h = 48, 44; im = np.zeros((h, w, 3), 'float32'); a = np.zeros((h, w), bool)
    if k == 'ink':
        for cx, by, cw, ch, sw, sh in ((14, 38, 13, 20, 5, 14), (34, 39, 12, 17, 5, 11), (24, 42, 15, 25, 6, 14)): shroom(im, a, cx, by, cw, ch, sw, sh, CAPS[pal], 0, True, cx)
    else:
        for cx, by, cw, ch, sw, sh in ((12, 37, 18, 9, 5, 12), (36, 38, 20, 10, 6, 9), (24, 42, 28, 14, 8, 18)): shroom(im, a, cx, by, cw, ch, sw, sh, CAPS[pal], sp, True, cx)
    put('uw_' + k, im, a)
    w, h = 26, 24; im = np.zeros((h, w, 3), 'float32'); a = np.zeros((h, w), bool); shroom(im, a, 13, 21, 21, 11, 6, 9, CAPS[pal], sp, True, 5); put('uw_i_' + k, im, a)
w, h = 40, 14; x, y, f, m = grid(w, h); a = np.zeros((h, w), bool); im = np.zeros((h, w, 3), 'float32')
for cx, r in ((9, 3), (20, 4), (31, 3)): s = (np.abs(x - cx) < r) & (y > 5) & (y < 13); im[s] = tone(ST, 3.4 - (x - cx) * .4 + (f - .5))[s]; a |= s; c = np.hypot((x - cx) / r, (y - 6) / 1.8) < 1; im[c] = ST[5]; a |= c
put('uw_stump', im, a)
# the great ones that hold the roof up
for i, (pal, w, h, cw, ch, sw, sh, sp) in enumerate((('heart', 92, 118, 88, 36, 20, 76, 12), ('ink', 72, 100, 66, 34, 15, 62, 0), ('gold', 104, 92, 100, 30, 24, 56, 9), ('moon', 60, 82, 54, 24, 13, 54, 8))):
    im = np.zeros((h, w, 3), 'float32'); a = np.zeros((h, w), bool); shroom(im, a, w / 2, h - 2, cw, ch, sw, sh, CAPS[pal], sp, True, i + 40); x, y, f, m = grid(w, h); rg = a & (np.abs(y - (h - sh * .55) - np.abs(x - w / 2) * -.1) < 2.4) & (np.abs(x - w / 2) < sw * .72); im[rg] = ST[2]; put('uw_big%d' % i, im, a)
# one you can jump on, and one that would rather you didn't
for sq in (0, 1): w, h = 56, 32; im = np.zeros((h, w, 3), 'float32'); a = np.zeros((h, w), bool); shroom(im, a, 28, 30, 52, 12 if sq else 17, 22, 7 if sq else 11, CAPS['gold'], 8, True, 9); put('uw_hop%d' % sq, im, a)
for op in (0, 1):
    w, h = 40, 32; x, y, f, m = grid(w, h); a = np.hypot((x - 19.5) / (17 if not op else 18), (y - 19) / (13 if not op else 7) - (0 if not op else .75)) < 1; im = tone(CAPS['pale'], 4.8 - (x - 14) * .09 - (y - 8) * .12 + (f - .5) * 1.4 - ((np.mod(x + y * 2, 7) < 1) & (m > .45)) * 1.4)
    if op: q = np.hypot((x - 19.5) / 11, (y - 20) / 3.6) < 1; im[q] = CAPS['pale'][0]
    else: q = np.hypot(x - 19, (y - 7) * 1.6) < 3; im[q] = CAPS['pale'][1]
    put('uw_puff%d' % op, im, a)
# the Old Mother: as wide as a barn, asleep, with her face mostly gone into the folds
w, h = 190, 158; im = np.zeros((h, w, 3), 'float32'); a = np.zeros((h, w), bool); shroom(im, a, 95, 154, 184, 74, 74, 78, CAPS['heart'], 26, True, 77); x, y, f, m = grid(w, h)
fr = (np.hypot((x - 95) / 90, (y - 76) / 17) < 1) & (y > 76); im[fr] = tone(ST, 3.6 - (np.mod(x, 5) < 1.4) * 1.6 - (y - 76) * .08)[fr]; a |= fr
for sx in (-1, 1): ey = (np.abs(y - (112 + np.abs(x - 95 - sx * 15) ** 2 * -.05)) < 1.3) & (np.abs(x - 95 - sx * 15) < 8); im[ey] = ST[0]; bg = (np.abs(y - (116 + np.abs(x - 95 - sx * 15) ** 2 * -.04)) < .9) & (np.abs(x - 95 - sx * 15) < 6); im[bg] = ST[2]
mo = (np.abs(y - (128 - np.abs(x - 95) ** 2 * .03)) < 1.2) & (np.abs(x - 95) < 10); im[mo] = ST[0]
bd = a & (y > 134) & (np.abs(x - 95) < 40) & (np.mod(x + np.sin(y * .3) * 3, 7) < 1.3); im[bd] = ST[1]
for cx, by, cw, ch, sw, sh in ((38, 154, 30, 13, 8, 16), (154, 155, 34, 15, 9, 20), (62, 156, 18, 9, 5, 9), (131, 156, 16, 8, 5, 8)): shroom(im, a, cx, by, cw, ch, sw, sh, CAPS['moon'], 5, True, cx)
put('uw_mother', im, a)
# roots grown into an arch: both ways out
w, h = 84, 78; x, y, f, m = grid(w, h); RT = hx('1e140e 34241a 503a28 70543a 927250 b6966e d8be94'); rr = np.hypot((x - 41.5) / 38, (y - 42) / 40); a = ((rr < 1) & ((np.hypot((x - 41.5) / 25, (y - 44) / 30) > 1)) & (y < 44)) | ((np.abs(np.abs(x - 41.5) - 31.5) < 7 + np.clip(y - 62, 0, 20) * .5) & (y >= 40) & (y < 77)); im = tone(RT, 3.8 + np.sin((np.arctan2(y - 42, x - 41.5) * 14 if False else x * .9 + y * .25)) * 1.1 - rr * .4 + (f - .5) * 1.4); hl = (np.hypot((x - 41.5) / 25, (y - 44) / 30) < 1) & (y < 44) | (np.abs(x - 41.5) < 25) & (y >= 44) & (y < 76); im[hl] = tone(hx('06080a 0a0e10 0e1618 142022 1c2e2e 28403c 3a5a50'), .4 + np.clip((y - 40) / 12, 0, 3))[hl]; a |= hl; mo = a & ~hl & (m > .62); im[mo] = tone(CAPS['moon'], 1.6 + (f - .5) * 2)[mo]; put('uw_arch', im, a)
# the Long Acre: a sluice board shut and up, with its marks, and the field gate
for op in (0, 1):
    for n in (1, 2, 3):
        w, h = 34, 44; x, y, f, m = grid(w, h); im = np.zeros((h, w, 3), 'float32'); po = (np.abs(np.abs(x - 16.5) - 13) < 2.6) & (y > 5) & (y < 43); im[po] = tone(RT, 4.2 - np.mod(x, 5) * .5 + (f - .5))[po]; a = po.copy(); tp = (np.abs(x - 16.5) < 16) & (y > 3) & (y < 8); im[tp] = tone(RT, 4.8 - (y - 4) * .6 + (f - .5))[tp]; a |= tp
        y0, y1 = (12, 28) if op else (22, 42); b = (np.abs(x - 16.5) < 11) & (y >= y0) & (y < y1); im[b] = tone(RT, 3.4 - (np.mod(y - y0, 6) < 1) * 1.8 + (f - .5))[b]; a |= b; s = (np.abs(x - 16.5) < 1.3) & (y >= 7) & (y < y0); im[s] = (150, 156, 166); a |= s
        for q_ in range(n): c = (np.abs(x - (16.5 + (q_ - (n - 1) / 2) * 6)) < 1.2) & (y > y0 + 6) & (y < y0 + 13); im[c] = (244, 226, 170)
        put('uw_slu%d%s' % (n, 'o' if op else 'c'), im, a)
# the gate, side on and shut, and swung back against the hedge; the way down under the thorns
w, h = 14, 44; x, y, f, m = grid(w, h); a = (np.abs(x - 6.5) < 5) & ((y < 14) | (y > 28)); im = tone(RT, 4.0 - np.abs(x - 5) * .5 + (f - .5)); b = (np.abs(x - 6.5) < 2.6) & (y >= 9) & (y < 36); a |= b; im[b] = tone(RT, 5.0 - (np.mod(y, 5) < 1) * 2.2 + (f - .5))[b]; put('uw_gate0', im, a)
w, h = 44, 26; x, y, f, m = grid(w, h); im = tone(RT, 4.2 - np.mod(x, 7) * .16 + (f - .5)); a = (np.abs(x - 3) < 3.2) & (y > 1); a |= (np.abs(x - 40) < 2.4) & (y > 4) & (y < 24)
for q in (7, 12, 17, 22): a |= (np.abs(y - q) < 1.6) & (x > 3) & (x < 42)
a |= (np.abs(y - (22 - (x - 4) * .42)) < 1.4) & (x > 3) & (x < 40); put('uw_gate1', im, a)
w, h = 46, 34; x, y, f, m = grid(w, h); e = np.hypot((x - 22.5) / 22, (y - 17) / 15.5) + (m - .5) * .14; a = e < 1; im = tone(RT, 3.4 - (e - .7) * 3 + (f - .5) * 1.6); q = e < .72; im[q] = tone(hx('040608 080c10 0e141a 162028 1e3030 28483e 3c6a58'), np.clip(2.6 - (y - 8) * .22, 0, 6) + (f - .5))[q]
la = q & (((np.abs(np.abs(x - 22.5) - 6) < 1.4) & (y > 4)) | ((np.abs(x - 22.5) < 6) & (np.mod(y, 5) < 1.4) & (y > 6))); im[la] = tone(RT, 5.4 - y * .16)[la]; put('uw_hole', im, a)
# what a chamber's got of its own: roots down from the roof, a log gone to mushrooms, a crowd of little ones, a shelf of brackets
for i, (w, h) in enumerate(((66, 60), (44, 74))):
    x, y, f, m = grid(w, h); im = np.zeros((h, w, 3), 'float32'); a = np.zeros((h, w), bool); r_ = np.random.RandomState(60 + i)
    for k in range(13 if i == 0 else 9):
        x0 = 5 + r_.rand() * (w - 10); ln = h * (.35 + .62 * r_.rand()); th = 1.6 + 2.6 * r_.rand(); cx = x0 + np.sin(y * .13 + k) * 3 * (y / h); q = (np.abs(x - cx) < th * (1.15 - y / ln)) & (y < ln); im[q] = tone(RT, 3.9 - (x - cx) / th * .9 - y / h * 1.4 + (f - .5))[q]; a |= q
        if k % 3 == 0: q = np.hypot(x - (x0 + np.sin((ln - 3) * .13 + k) * 3 * ((ln - 3) / h)), y - ln + 2) < 2.2; im[q] = CAPS['moon'][5]; a |= q
    put('uw_roots%d' % i, im, a, .5)
w, h = 74, 40; x, y, f, m = grid(w, h); im = np.zeros((h, w, 3), 'float32'); a = (np.abs(y - 28 - np.sin(x * .1)) < 9) & (x > 4) & (x < 66); im[a] = tone(RT, 4.6 - (y - 20) * .22 + (np.mod(y + np.sin(x * .3) * 1.5, 4) < 1.1) * -1.4 + (f - .5))[a]; q = np.hypot((x - 66) / 5, (y - 28.5) / 9.2) < 1; im[q] = tone(RT, 5.2 - np.mod(np.hypot((x - 66) / 5, (y - 28.5) / 9.2) * 5, 1.6) * 1.6)[q]; a |= q
mo = a & (y < 25) & (m > .44); im[mo] = tone(CAPS['moon'], 2.2 + (f - .5) * 2)[mo]
for cx, by, cw, ch, sw, sh, pl in ((14, 23, 13, 6, 3, 7, 'velvet'), (25, 22, 17, 8, 4, 10, 'velvet'), (37, 23, 11, 5, 3, 6, 'gold'), (50, 22, 15, 7, 4, 9, 'gold')): shroom(im, a, cx, by, cw, ch, sw, sh, CAPS[pl], 3, True, cx)
put('uw_log', im, a)
w, h = 60, 28; im = np.zeros((h, w, 3), 'float32'); a = np.zeros((h, w), bool)
for by, cx, z, pl in ((17, 30, 1.3, 'moon'), (19, 13, 1.0, 'moon'), (20, 47, 1.1, 'moon'), (23, 22, .8, 'heart'), (24, 38, 1.0, 'moon'), (26, 9, .7, 'moon'), (26, 52, .8, 'heart'), (27, 29, .7, 'moon')): shroom(im, a, cx, by, 10 * z, 5 * z, 2.4, 7 * z, CAPS[pl], 0, False, 1)
put('uw_tiny', im, a, .5)
# the crack in the rock at the top of the Long Acre: an outcrop with the arch grown into it
w, h = 176, 124; x, y, f, m = grid(w, h); n_ = noise(w, h, 14, 88) * .6 + noise(w, h, 6, 89) * .4; e = ((np.abs(x - 87.5) / 87) ** 2.6 + (np.abs(y - 122) / 106) ** 2.6) ** (1 / 2.6) + (noise(w, h, 22, 90) - .5) * .20 + (noise(w, h, 7, 91) - .5) * .08; a = (e < 1) & (y < 122)
cr = (np.abs(noise(w, h, 15, 92) - .5) < .022) | (np.abs(noise(w, h, 24, 93) - .5) < .016); lt = np.gradient(noise(w, h, 18, 94), axis=1) * 26 + np.gradient(noise(w, h, 18, 95), axis=0) * -20
im = tone(RK, 4.6 - (y / h) * 1.7 - (x - 87) / w * 1.4 + lt + (n_ - .5) * 1.8 + (f - .5) * .8 - cr * 2.2); tp = a & (dn(~a, 1) | dn(~a, 5) | (n_ > .60) & (y < 84)); im[tp] = tone(GR, 3.0 + (f - .5) * 2.6 - (y / h) * 1.2 + (~dn(a, 2)) * 1.6)[tp]
v_ = np.asarray(spr['uw_arch'].resize((spr['uw_arch'].width // 2, spr['uw_arch'].height // 2), 0)); ah, aw = v_.shape[:2]; oy, ox = 121 - ah, 88 - aw // 2; q = np.zeros((h, w), bool); q[oy:oy + ah, ox:ox + aw] = v_[..., 3] > 0; sh_ = (np.roll(q, 3, 1) | np.roll(q, -3, 1) | up(q, 3)) & ~q; im[sh_ & a] *= .55; put('po_crack', im, a, .45)
base = spr['po_crack']; base.alpha_composite(spr['uw_arch'], (ox * 2, oy * 2))
# farm things that have stood out a while: a haystack, a plough, a trough
w, h = 56, 50; x, y, f, m = grid(w, h); HY = hx('5a3c14 86601e b08630 d0a644 e6c462 f4dc8c fff2c0'); a = (np.hypot((x - 27.5) / 26, (y - 47) / 45) < 1) & (y < 48) & ((y > 9) | (np.abs(x - 27.5) < 9)); im = tone(HY, 4.6 - (x - 18) * .055 - (y - 10) * .035 + (f - .5) * 2.2 - (np.mod(x * .8 + np.sin(y * .5) * 2 + n_[:h, :w] * 8, 5) < 1) * 1.3); q = a & (np.abs(y - 22 - (x - 27) ** 2 * -.012) < 1.1); im[q] = RT[2]; q = (np.abs(x - 27.5) < 1.4) & (y < 10) & (y > 0); im[q] = RT[4]; a |= q; put('po_hay', im, a)
w, h = 58, 34; x, y, f, m = grid(w, h); im = np.zeros((h, w, 3), 'float32'); a = np.zeros((h, w), bool)
for (ax, ay), (bx, by), th, pl, lv in (((8, 6), (34, 24), 1.9, RT, 4.2), ((14, 2), (38, 22), 1.7, RT, 3.6), ((30, 22), (56, 17), 2.2, RT, 4.6), ((34, 20), (36, 31), 2.4, RK, 4.6), ((36, 31), (24, 32), 2.2, RK, 5.4), ((48, 18), (48, 28), 1.4, RK, 3.4)): q = segd(x, y, (ax, ay), (bx, by)) < th; im[q] = tone(pl, lv + (f - .5) * 1.4)[q]; a |= q
e = np.hypot(x - 48, y - 28); q = (e < 5) & (e > 2.6); im[q] = tone(RK, 3.8 + (f - .5))[q]; a |= q; put('po_plough', im, a)
sheet = Image.new('RGBA', (840, 1500)); X_ = Y_ = sh = 0; rects = {}
for k, im in sorted(spr.items(), key=lambda t: -t[1].height):
    im = im.crop((0, im.getbbox()[1], im.width, im.getbbox()[3]))
    if X_ + im.width + 2 > 840: X_, Y_, sh = 0, Y_ + sh + 2, 0
    sheet.paste(im, (X_, Y_)); rects[k] = [X_, Y_, im.width, im.height]; X_ += im.width + 2; sh = max(sh, im.height)
sheet.crop((0, 0, 840, Y_ + sh)).save(OUT + '/under.png'); p = OUT + '/atlas.json'; at = json.load(open(p))
for k in [k for k, v_ in at.items() if v_['f'] == 'under.png']: del at[k]
for k, r in rects.items(): assert k not in at, k; at[k] = {'f': 'under.png', 'r': r}
json.dump(at, open(p, 'w'), separators=(',', ':')); print(len(rects), sheet.size, Y_ + sh)
