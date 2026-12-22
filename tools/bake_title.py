#!/usr/bin/env python3
"""Bakes the title screen (v1.5) and the shipping bin: art/title_sky.png, title_cloud.png, title_land.png, title_logo.png
and art/farmbin.png (bn_shut, bn_ajar, bn_open in art/atlas.json).
  python3 -I tools/bake_title.py <glacial Layers dir> <High Forest/Trees/Background.png> <project/art>
Mountains and clouds are Vicente Nitti's Glacial Mountains and the pines Legacy-Fantasy High Forest, both put into dusk
colours; the houses, oak, arch and turf are the valley's own. The sky, the logo and the bin are drawn here. hub.gd draws
everything that moves (stars, fire, smoke, lights) on top, so keep its positions in step with LIGHTS below."""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont
GLAC, FOREST, OUT = sys.argv[1:4]
rnd = random.Random(15); W, H = 1280, 720
at = json.load(open(OUT + '/atlas.json')); sheets = {}
def piece(k):
    v = at[k]; r = v['r']; s = sheets.setdefault(v['f'], Image.open(OUT + '/' + v['f']).convert('RGBA')); return s.crop((r[0], r[1], r[0] + r[2], r[1] + r[3]))
def lum(a): return a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
def ramp(l, st): return np.stack([np.interp(l, [s[0] for s in st], [s[1][k] for s in st]) for k in range(3)], -1)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47
def dith(h, w): return np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
x2 = lambda i, k=2: i.resize((i.width * k, i.height * k), 0)
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2
    return np.asarray(Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC).crop((0, 0, w, h)), 'float32') / 255
# ---------------------------------------------------------------- the sky: dusk, dithered between steps so it has no bands
SKY = [(0, (16, 18, 46)), (45, (26, 32, 76)), (85, (50, 54, 114)), (115, (94, 78, 140)), (140, (164, 104, 140)), (160, (226, 146, 124)), (178, (252, 198, 140)), (210, (255, 226, 170))]
hh, ww = 260, 640
yy = np.mgrid[0:hh, 0:ww][0].astype('float32'); n = noise(ww, hh, 80, 3) * 14 - 7
v = yy + n * (yy / 260); q = np.clip(np.floor(v / 9.0 + dith(hh, ww)) * 9.0, 0, 300)
sky = Image.fromarray(ramp(q, SKY).astype('uint8')); sq = ImageDraw.Draw(sky); mx, my_ = 572, 50                          # the moon, with a lit edge and seas on it
for r_, k_ in ((44, 10), (36, 16), (30, 24)):
    o_ = Image.new('RGBA', sky.size); ImageDraw.Draw(o_).ellipse([mx - r_, my_ - r_, mx + r_, my_ + r_], fill=(196, 206, 255, k_)); sky.paste(Image.alpha_composite(sky.convert('RGBA'), o_).convert('RGB'))
sq.ellipse([mx - 24, my_ - 24, mx + 24, my_ + 24], fill=(214, 210, 226)); sq.ellipse([mx - 24, my_ - 24, mx + 20, my_ + 21], fill=(246, 240, 226)); sq.ellipse([mx - 21, my_ - 22, mx + 13, my_ + 15], fill=(255, 251, 238))
for a_, b_, r_ in ((-8, -6, 6), (6, 4, 5), (-3, 10, 4), (9, -11, 3), (-14, 6, 3), (2, -14, 2)): sq.ellipse([mx + a_ - r_, my_ + b_ - r_, mx + a_ + r_, my_ + b_ + r_], fill=(226, 220, 214)); sq.arc([mx + a_ - r_, my_ + b_ - r_, mx + a_ + r_, my_ + b_ + r_], 20, 160, fill=(255, 254, 246))
x2(sky).save(OUT + '/title_sky.png')
# ---------------------------------------------------------------- clouds, on their own so they can drift. They tile
c = np.asarray(Image.open(GLAC + '/clouds_bg.png').convert('RGBA')).astype('float32').copy(); a = c[..., 3] > 0; l = lum(c)
c[..., :3] = ramp(l, [(l[a].min(), (92, 74, 128)), (np.median(l[a]), (150, 104, 142)), (l[a].max(), (246, 178, 150))]); c[..., 3] = np.where(a, 200, 0)
cl = Image.fromarray(c.astype('uint8')); x2(cl.crop((0, 0, cl.width, 170))).save(OUT + '/title_cloud.png')
# ---------------------------------------------------------------- the land
im = Image.new('RGBA', (W, H))
def recol(i, st, k=1.0):
    a = np.asarray(i.convert('RGBA')).astype('float32').copy(); o = a[..., 3] > 0; l = lum(a); lo, hi = np.percentile(l[o], 2), np.percentile(l[o], 99.5); a[..., :3] = ramp((l - lo) / max(1, hi - lo) * 100, st) * k; return Image.fromarray(a.clip(0, 255).astype('uint8'))
m = Image.open(GLAC + '/glacial_mountains.png').convert('RGBA'); m = recol(m, [(0, (54, 50, 96)), (45, (82, 74, 128)), (75, (170, 122, 158)), (100, (255, 214, 184))]); m = x2(m)
for x in (-300, 468, 1236): im.alpha_composite(m.transpose(Image.FLIP_LEFT_RIGHT) if x == 468 else m, (max(0, x), 118 if x != 468 else 142), (max(0, -x), 0))
def hills(base, amp, seed, st, step, haze=None):      # rolling wood, one row of pines after another
    k = noise(W, 8, 200, seed)[0] * amp + noise(W, 8, 60, seed + 1)[0] * amp * 0.35
    fr = Image.open(FOREST).convert('RGBA').crop((0, 0, 346, 256)); fr = recol(fr, st); trees = [fr.crop((0, 0, 95, 256)), fr.crop((111, 0, 208, 256)), fr.crop((224, 0, 346, 256))]
    fl = Image.new('RGBA', (W, H)); a = np.zeros((H, W, 4), 'uint8'); y = np.mgrid[0:H, 0:W][0]; edge = base - k; a[y >= edge[None, :] + 34] = st[0][1] + (255,); fl = Image.fromarray(a)
    for x in range(-60, W, step):
        t = rnd.choice(trees); s = rnd.uniform(0.34, 0.5); t = t.resize((int(t.width * s), int(t.height * s)), 0); yb = int(edge[min(W - 1, max(0, x + t.width // 2))]) + rnd.randrange(-8, 10); t = t.crop((0, 0, t.width, min(t.height, 90)))
        if x + t.width <= 0: continue
        fl.alpha_composite(t, (max(0, x), max(0, yb - 30)), (max(0, -x), 0))
    im.alpha_composite(fl)
hills(420, 56, 21, [(0, (58, 56, 104)), (60, (74, 72, 120)), (100, (112, 98, 142))], 34)
hills(468, 44, 31, [(0, (34, 42, 78)), (60, (46, 60, 94)), (100, (78, 88, 118))], 30)
# ---------------------------------------------------------------- the valley floor and Lanternrest, a long way down, with its lamps lit
g = np.asarray(im).copy(); y, x = np.mgrid[0:H, 0:W].astype('float32')
k = noise(W, 8, 240, 41)[0] * 26 + noise(W, 8, 50, 42)[0] * 8; ed = 470 - k; f = y >= ed[None, :]
nn = noise(W, H, 46, 43) * 0.6 + noise(W, H, 12, 44) * 0.4; band = np.floor(np.clip((y - ed[None, :]) / 200 * 5 + nn * 2.2 + np.repeat(np.repeat(dith(H // 2, W // 2), 2, 0), 2, 1), 0, 6))
g[f, :3] = ramp(band, [(0, (52, 78, 92)), (2, (42, 72, 78)), (4, (32, 58, 64)), (6, (24, 44, 54))]).astype('uint8')[f]; g[f, 3] = 255
rv = np.abs(x - (560 + np.sin(y / 34.0) * 60 + (y - 480) * 0.9)) < 5 + (y - 470) * 0.16; rv &= f & (y > ed[None, :] + 8)                     # the river, holding the last of the light
g[rv, :3] = ramp(np.clip((y - 470) / 1.2 + nn * 34, 0, 100), [(0, (250, 196, 150)), (40, (176, 128, 158)), (100, (74, 92, 140))]).astype('uint8')[rv]; im = Image.fromarray(g)
LIGHTS = []
def night(i, mul, lit=True, top=0.0):
    a = np.asarray(i.convert('RGBA')).astype('float32').copy(); r, gg, b = a[..., 0], a[..., 1], a[..., 2]; o = a[..., 3] > 0
    win = o & (((b > 120) & (gg > 130) & (r < gg - 30) & (gg - r + b - r > 110)) | ((r > 200) & (gg > 170) & (b < 150))) if lit else np.zeros(o.shape, bool)
    if lit and top: win[:int(o.shape[0] * top)] = False
    l = lum(a); out = a.copy(); out[..., :3] = a[..., :3] * np.array(mul) + np.array((6, 8, 18)); out[win, :3] = ramp(l[win], [(110, (238, 138, 56)), (170, (255, 196, 96)), (230, (255, 240, 180))]); return Image.fromarray(out.clip(0, 255).astype('uint8')), win
q = ImageDraw.Draw(im)                              # the home fields, in strips, and a hedge between each
for i_ in range(9):
    fx, fy = 400 + i_ * 26 - (i_ // 3) * 66, 536 + (i_ // 3) * 19; c_ = [(66, 88, 84), (84, 92, 80), (50, 80, 78), (92, 84, 88)][(i_ * 3) % 4]
    q.polygon([(fx, fy), (fx + 22, fy), (fx + 30, fy + 15), (fx + 7, fy + 15)], fill=c_ + (255,)); [q.line([(fx + 3 + j * 5, fy + 1), (fx + 10 + j * 5, fy + 14)], fill=tuple(v_ - 12 for v_ in c_) + (255,)) for j in range(4)]
for k_, bx, by, s in sorted([('cl_hs6', 478, 498, .19), ('cl_hs9', 528, 492, .18), ('cl_hall', 604, 494, .25), ('cl_hs7', 664, 490, .18), ('cl_hs8', 712, 498, .19), ('cl_store', 500, 522, .22), ('cl_smith', 672, 520, .21), ('cl_hosp', 738, 528, .22), ('cl_hs5', 784, 508, .19), ('cl_hs9', 446, 516, .19), ('cl_hs7', 560, 512, .18)], key=lambda t: t[2]):
    p, _ = night(piece(k_), (0.66, 0.62, 0.90)); p = p.resize((int(p.width * s), int(p.height * s)), Image.LANCZOS); a = np.asarray(p).copy(); a[..., 3] = np.where(a[..., 3] > 120, 255, 0); p = Image.fromarray(a); im.alpha_composite(p, (bx - p.width // 2, by - p.height))
    q = ImageDraw.Draw(im); q.line([(bx - p.width // 2, by), (bx + p.width // 2, by)], fill=(22, 40, 50, 255))
    for j in range(2): q.rectangle([bx - 8 + j * 12, by - 9, bx - 6 + j * 12, by - 7], fill=(255, 214, 124, 255))
q = ImageDraw.Draw(im)
for lx, ly in ((430, 528), (474, 534), (532, 534), (578, 530), (604, 508), (640, 532), (700, 536), (776, 538), (812, 522), (596, 556), (640, 574)): q.rectangle([lx, ly - 9, lx + 1, ly], fill=(30, 30, 50, 255)); q.rectangle([lx - 1, ly - 13, lx + 2, ly - 9], fill=(255, 224, 140, 255)); LIGHTS.append((lx, ly - 11))
# ---------------------------------------------------------------- the near hill: turf, the farmhouse, the fence, the oak, and the way down
lev = Image.open(OUT + '/cl_lev.png').convert('RGBA'); cut = lambda X, Y, w_=32, h_=32: lev.crop((X, Y, X + w_, Y + h_))
gt = [cut(a_, b_) for a_ in (64, 96) for b_ in (64, 96)] * 5 + [cut(1216 + 32 * i, 896 + 32 * j) for i in range(10) for j in range(8)]
tf = Image.new('RGBA', (W, H))
for Y in range(544, H, 32):
    for X in range(0, W, 32): tf.paste(rnd.choice(gt), (X, Y))
xs = np.arange(W, dtype='float32'); crest = 616 - 34 * np.exp(-((xs - 230) / 260) ** 2) - 26 * np.exp(-((xs - 1130) / 240) ** 2) + noise(W, 8, 30, 51)[0] * 8 + 14 * np.exp(-((xs - 640) / 170) ** 2)
a = np.asarray(tf).astype('float32').copy(); l = lum(a); edge = y - crest[None, :]; mk = edge >= 0
a[..., :3] = ramp(l + nn * 30 - np.clip(edge / 5, 0, 26), [(40, (18, 36, 48)), (80, (34, 70, 62)), (115, (58, 104, 70)), (150, (104, 146, 86)), (185, (170, 190, 116))]); a[..., 3] = np.where(mk, 255, 0)
rim = mk & (edge < 4); a[rim, :3] = (196, 178, 128)                                                                                       # the last light along the top of it
tf = Image.fromarray(a.clip(0, 255).astype('uint8'))
sh = Image.new('RGBA', (W, H)); im.alpha_composite(tf)
def put(k_, X, Y, s=1.0, mul=(0.62, 0.60, 0.88), lit=True, flip=False):
    p, w_ = night(piece(k_), mul, lit, 0.5)
    if s != 1.0: p = p.resize((int(p.width * s), int(p.height * s)), 0)
    if flip: p = p.transpose(Image.FLIP_LEFT_RIGHT)
    s_ = Image.new('RGBA', im.size); ImageDraw.Draw(s_).ellipse([X - p.width * .46, Y - 12, X + p.width * .46, Y + 12], fill=(8, 14, 30, 110)); im.alpha_composite(s_); im.alpha_composite(p, (max(0, int(X - p.width / 2)), max(0, int(Y - p.height))), (max(0, -int(X - p.width / 2)), 0)); return p
put('cl_pine2', 330, 604, 1.2, (0.46, 0.54, 0.80), False); put('cl_pine', 52, 612, 1.3, (0.46, 0.54, 0.80), False)
hs = put('cl_house', 190, 640, 1.0); 
put('a11_oak', 1176, 640, 1.25, (0.50, 0.52, 0.80), False); put('cl_pine', 1262, 660, 1.5, (0.42, 0.48, 0.74), False); put('cl_pine2', 1016, 616, 1.1, (0.44, 0.52, 0.78), False)
# the arch, and steps going down under it into the light
ax, ay = 690, 668; q = ImageDraw.Draw(im)
q.ellipse([ax - 62, ay - 16, ax + 62, ay + 18], fill=(16, 26, 44, 255)); q.ellipse([ax - 54, ay - 12, ax + 54, ay + 14], fill=(10, 40, 58, 255))
for i, c_ in enumerate(((30, 92, 110), (54, 150, 158), (120, 220, 208), (206, 255, 240))): w_ = 44 - i * 9; q.rectangle([ax - w_, ay - 8 + i * 5, ax + w_, ay - 4 + i * 5], fill=c_ + (255,)); q.rectangle([ax - w_, ay - 4 + i * 5, ax + w_, ay - 4 + i * 5], fill=(14, 44, 62, 255))
put('a11_arch', ax, ay + 12, 1.15, (0.56, 0.72, 0.88), False)
for X, s in ((760, 1.0), (612, .9), (880, 1.2), (96, 1.0), (300, .9), (980, 1.0), (560, .8)): p, _ = night(piece('cl_tuft'), (0.6, 0.66, 0.8), False); im.alpha_composite(p, (int(X), int(crest[X] + 24 + (X * 7) % 50)))
W_ = [(34, 28, 44, 255), (62, 46, 62, 255), (96, 70, 78, 255), (150, 108, 98, 255)]
q = ImageDraw.Draw(im)                                                                                                                         # the fence along the front
for X in list(range(-10, 380, 46)) + list(range(850, 1290, 46)):
    Y = 704
    for r_ in (16, 30): q.rectangle([X, Y - r_ - 6, X + 46, Y - r_], fill=W_[1], outline=W_[0]); q.line([(X, Y - r_ - 6), (X + 46, Y - r_ - 6)], fill=W_[3])
for X in list(range(-10, 380, 46)) + list(range(850, 1290, 46)): q.rectangle([X, 658, X + 9, 712], fill=W_[1], outline=W_[0]); q.rectangle([X + 1, 659, X + 3, 711], fill=W_[2]); q.rectangle([X + 1, 658, X + 8, 660], fill=W_[3])
im.save(OUT + '/title_land.png')
# ================================================================ the name
F = OUT + '/fonts/grenze-gotisch-latin-700-normal.woff2'
def word(txt, size, track, st, ol):
    f = ImageFont.truetype(F, size); w_ = int(sum(f.getlength(c) + track for c in txt)) + 16; m_ = Image.new('L', (w_, size + 22)); q = ImageDraw.Draw(m_); X = 8.0
    for c in txt: q.text((X, 4), c, fill=255, font=f); X += f.getlength(c) + track
    b = np.asarray(m_) > 118; h_, w_ = b.shape; sl = lambda dx, dy: np.roll(np.roll(b, dx, 1), dy, 0)
    big = b.copy()
    for dx in range(-ol, ol + 1):
        for dy in range(-ol, ol + 2):
            if abs(dx) + abs(dy) <= ol + 1: big |= sl(dx, dy)
    deep = big.copy()
    for d_ in range(1, 4): deep |= np.roll(big, d_, 0)
    rows = np.where(b.any(1))[0]; t = (np.mgrid[0:h_, 0:w_][0] - rows[0]) / max(1, rows[-1] - rows[0]) * 100; o = np.zeros((h_, w_, 4), 'uint8')
    o[deep] = (16, 10, 26, 255); o[big] = (58, 26, 40, 255); q_ = np.floor(t / 7 + dith(h_, w_) * 1.2) * 7; o[b, :3] = ramp(np.clip(q_, 0, 100), st).astype('uint8')[b]; o[b, 3] = 255
    hi = b & ~sl(0, 1); o[hi, :3] = (255, 252, 226); lo = b & ~sl(0, -1); o[lo, :3] = np.array(st[-1][1]) * .7; rt = b & ~sl(-1, 0) & ~hi; o[rt, :3] = (o[rt, :3] * .82).astype('uint8'); return Image.fromarray(o)
GOLD = [(0, (255, 244, 196)), (30, (255, 218, 122)), (55, (246, 172, 70)), (78, (222, 116, 52)), (100, (168, 66, 48))]; ICE = [(0, (240, 255, 250)), (50, (150, 226, 220)), (100, (62, 142, 170))]
A = word('SUMMONFORGE', 66, 1.0, GOLD, 2); B = word('DESCENT', 27, 9.0, ICE, 1); lg = Image.new('RGBA', (max(A.width, B.width) + 8, A.height + 40)); lg.alpha_composite(A, (0, 0)); bx = (A.width - B.width) // 2 + 6; by = A.height - 18; lg.alpha_composite(B, (bx, by))
q = ImageDraw.Draw(lg); my = by + 20
for s_, x0 in ((-1, bx - 4), (1, bx + B.width - 6)):                                                                                      # a rule either side, with the four elements on it
    x1 = x0 + s_ * 92; q.rectangle([min(x0, x1), my - 1, max(x0, x1), my + 2], fill=(16, 10, 26, 255)); q.line([(x0, my), (x1, my)], fill=(255, 218, 122, 255)); q.line([(x0, my + 1), (x1, my + 1)], fill=(190, 104, 52, 255))
    for j, c_ in enumerate(((255, 128, 64), (74, 164, 240)) if s_ < 0 else ((150, 226, 160), (206, 160, 98))):
        gx = x0 + s_ * (30 + j * 36); q.polygon([(gx - 7, my), (gx, my - 7), (gx + 7, my), (gx, my + 7)], fill=(16, 10, 26, 255)); q.polygon([(gx - 5, my), (gx, my - 5), (gx + 5, my), (gx, my + 5)], fill=c_ + (255,)); q.polygon([(gx - 3, my - 1), (gx, my - 4), (gx + 1, my - 1)], fill=tuple(min(255, v_ + 80) for v_ in c_) + (255,))
x2(lg.crop(lg.getbbox())).save(OUT + '/title_logo.png')
# ================================================================ the shipping bin: a slatted market crate with a hinged lid
O = (40, 24, 26, 255); P = [(82, 50, 36, 255), (126, 80, 48, 255), (170, 114, 66, 255), (212, 156, 94, 255), (238, 194, 130, 255)]; I = [(58, 60, 74, 255), (104, 110, 128, 255), (168, 176, 192, 255), (228, 234, 242, 255)]
CR = [((226, 120, 44), (255, 176, 88)), ((206, 60, 56), (246, 126, 104)), ((236, 206, 92), (255, 240, 170)), ((122, 172, 72), (182, 218, 118)), ((190, 96, 170), (232, 156, 214))]
def bin_(state):
    im = Image.new('RGBA', (56, 48)); q = ImageDraw.Draw(im); L, R, T, Bm = 3, 52, 23, 45
    if state == 2: q.polygon([(L + 2, 3), (R - 2, 3), (R, 17), (L, 17)], fill=P[1], outline=O); [q.line([(L + 3, y_), (R - 3, y_)], fill=P[0]) for y_ in (7, 12)]; q.line([(L + 3, 4), (R - 3, 4)], fill=P[3]); [q.rectangle([x_, 4, x_ + 3, 17], fill=I[1], outline=O) for x_ in (10, 42)]
    if state:                                             # what's in it, heaped
        q.rectangle([L, 16, R, 25], fill=(44, 28, 28, 255), outline=O)
        r = random.Random(4)
        for j in range(15): x_ = L + 4 + (j * 13) % 43; y_ = 17 + (j * 5) % 7 - (3 if 12 < x_ < 42 else 0); c_ = CR[r.randrange(5)]; q.ellipse([x_ - 3, y_ - 3, x_ + 3, y_ + 3], fill=c_[0], outline=O); q.point((x_ - 1, y_ - 1), fill=c_[1]); q.point((x_, y_ - 2), fill=c_[1])
    q.rectangle([L, T, R, Bm], fill=P[2], outline=O)
    for k_, y_ in enumerate((T + 1, T + 8, T + 15)):      # three boards, with grain and a dark gap between
        q.rectangle([L + 1, y_, R - 1, y_ + 5], fill=P[2]); q.line([(L + 1, y_), (R - 1, y_)], fill=P[3]); q.line([(L + 1, y_ + 5), (R - 1, y_ + 5)], fill=P[1]); q.line([(L + 1, y_ + 6), (R - 1, y_ + 6)], fill=O)
        for j in range(5): x_ = L + 6 + (j * 11 + k_ * 7) % 36; q.line([(x_, y_ + 2 + j % 2), (x_ + 4, y_ + 2 + j % 2)], fill=P[1])
    for x_ in (L, R - 6): q.rectangle([x_, T - 1, x_ + 6, Bm + 1], fill=P[1], outline=O); q.line([(x_ + 1, T), (x_ + 1, Bm)], fill=P[3]); [q.point((x_ + 3, y_), fill=I[2]) for y_ in (T + 3, T + 10, T + 18)]
    q.ellipse([20, T + 3, 35, T + 18], fill=(236, 226, 196, 255), outline=O); q.ellipse([22, T + 5, 33, T + 16], outline=(196, 120, 52, 255))              # the stamp: a coin with an ear of wheat
    q.line([(27, T + 7), (27, T + 14)], fill=(150, 92, 40, 255)); [(q.point((26 - d_ % 2, T + 7 + d_), fill=(196, 134, 52, 255)), q.point((29 - d_ % 2, T + 7 + d_), fill=(196, 134, 52, 255))) for d_ in range(6)]
    if state == 0:                                        # the lid, sloped to throw the rain off
        q.polygon([(L + 2, 9), (R - 2, 9), (R + 2, 22), (L - 2, 22)], fill=P[3], outline=O)
        for x_ in range(L + 8, R - 4, 9): q.line([(x_, 10), (x_ + (x_ - 28) // 12, 21)], fill=P[1])
        q.line([(L + 3, 10), (R - 3, 10)], fill=P[4]); q.rectangle([L - 2, 21, R + 2, 25], fill=P[2], outline=O); q.line([(L - 1, 22), (R + 1, 22)], fill=P[4])
        for x_ in (10, 42): q.polygon([(x_, 9), (x_ + 3, 9), (x_ + 4, 25), (x_, 25)], fill=I[1], outline=O); q.line([(x_ + 1, 10), (x_ + 1, 24)], fill=I[3])
        q.rectangle([25, 22, 30, 28], fill=I[1], outline=O); q.point((27, 25), fill=O); q.point((26, 23), fill=I[3])
    elif state == 1: q.polygon([(L, 6), (R, 6), (R + 2, 15), (L - 2, 15)], fill=P[3], outline=O); q.line([(L + 1, 7), (R - 1, 7)], fill=P[4]); q.rectangle([L - 2, 14, R + 2, 17], fill=P[2], outline=O); [q.rectangle([x_, 6, x_ + 3, 17], fill=I[1], outline=O) for x_ in (10, 42)]
    return x2(im)
sheet = Image.new('RGBA', (340, 96)); b = [bin_(i) for i in range(3)]
for k_ in [k_ for k_, v_ in at.items() if v_['f'] == 'farmbin.png']: del at[k_]
for i, k_ in enumerate(('bn_shut', 'bn_ajar', 'bn_open')): sheet.paste(b[i], (i * 114, 0)); at[k_] = {'f': 'farmbin.png', 'r': [i * 114, 0, 112, 94]}
sheet.save(OUT + '/farmbin.png'); json.dump(at, open(OUT + '/atlas.json', 'w'), separators=(',', ':'))
s = Image.open(OUT + '/title_sky.png').convert('RGBA'); pv = Image.new('RGBA', (W, H), (255, 226, 170, 255)); pv.alpha_composite(s, (0, 0)); pv.alpha_composite(im); lg = Image.open(OUT + '/title_logo.png'); pv.alpha_composite(lg, (60, 40)); print('logo', lg.size, 'cloud', Image.open(OUT + '/title_cloud.png').size, LIGHTS)
if len(sys.argv) > 4: pv.convert('RGB').save(sys.argv[4]); q = Image.new('RGBA', (1020, 290), (90, 140, 60, 255)); q.alpha_composite(x2(sheet, 3)); q.save(sys.argv[4].replace('.png', '_bin.png'))
