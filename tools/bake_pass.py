#!/usr/bin/env python3
"""Bakes the Mountain Pass (v2.0): art/pass_ground.png (spring, summer), _a (autumn), _w (winter) and art/pass.png
(Brann's bridge whole and broken, the spyglass, the guild's banner), and writes the mp_* rects into art/atlas.json.
  python3 -I tools/bake_pass.py <glacial Layers dir> <project/art>
Turf, rock, steps and water are Craftland's own tiles recoloured, greener and warmer at the foot, slate and snow at the
top, so the climb runs from the farm to Highland Ridge. Keep L1 L2 L3 STEPS BECK POOL in step with world_pass.gd."""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
GLAC, OUT = sys.argv[1:3]
lev = Image.open(OUT + '/cl_lev.png').convert('RGBA')
W, H, FACE = 1600, 1760, 128
BACK, BFOOT = 128, 290
L1 = [(0, 512), (256, 480), (704, 512), (1056, 480), (1408, 512)]
L2 = [(0, 800), (320, 832), (832, 800), (1152, 832), (1440, 800)]
L3 = [(0, 1184), (448, 1152), (736, 1184), (1120, 1216), (1408, 1184)]
STEPS = [(560, 1), (1000, 2), (576, 3)]
BECK = 1290; POOL = (1290, 1440, 190, 78)
PATHS = [[(576, 1480), (420, 1500), (240, 1486), (0, 1490)], [(640, 1760), (640, 1640), (576, 1480), (576, 1280)], [(576, 1150), (576, 1108), (250, 1096)], [(576, 1108), (800, 1080), (1000, 1010), (1000, 930)], [(1000, 1010), (1240, 1066), (1600, 1066)],
         [(1000, 800), (1000, 752), (780, 742), (560, 700), (560, 610)], [(560, 710), (150, 694)], [(560, 480), (560, 430), (800, 392), (800, 300)], [(800, 400), (1090, 430), (1240, 404), (1600, 392)], [(560, 430), (180, 442)], [(630, 1590), (860, 1500), (1090, 1400), (1090, 1330)]]
cut = lambda im, x, y, w=32, h=32: im.crop((x, y, x + w, y + h))
def ramp(l, st):
    xs = [s[0] for s in st]; return np.stack([np.interp(l, xs, [s[1][k] for s in st]) for k in range(3)], -1)
lum = lambda a: a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
def recol(im, green, rock):
    a = np.asarray(im).astype('float32').copy(); r, g, b = a[..., 0], a[..., 1], a[..., 2]; l = lum(a); gm = (g > r * 1.03) & (g > b)
    a[..., :3] = np.where(gm[..., None], ramp(l, green), ramp(l, rock)); return Image.fromarray(a.clip(0, 255).astype('uint8'))
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2
    g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC); return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0
grain = lambda w, h, s: np.repeat(np.repeat(np.random.RandomState(s).rand(h // 2 + 1, w // 2 + 1), 2, 0), 2, 1).astype('float32')[:h, :w]
def fill(tiles, seed):
    r = random.Random(seed); im = Image.new('RGBA', (W, H))
    for y in range(0, H, 32):
        for x in range(0, W, 32): im.paste(r.choice(tiles), (x, y))
    return np.asarray(im).copy()
def seg_d(ax, ay, bx, by):
    vx, vy = bx - ax, by - ay; t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / (vx * vx + vy * vy), 0, 1); return np.hypot(xx - ax - vx * t, yy - ay - vy * t)
def up(m, n): o = np.zeros_like(m); o[:-n] = m[n:]; return o
def dn(m, n): o = np.zeros_like(m); o[n:] = m[:-n]; return o
def paint(g, m, c, k=1.0): g[m, :3] = (g[m, :3] * (1 - k) + np.array(c) * k).astype('uint8')
yy, xx = np.mgrid[0:H, 0:W].astype('float32')
def steps(t):
    o = np.zeros(W, 'float32')
    for x, y in t: o[x:] = y
    return o
LIPS = [steps(L1), steps(L2), steps(L3)]
SNOW = [(30, (92, 112, 150)), (70, (150, 172, 206)), (100, (206, 220, 238)), (125, (232, 240, 249)), (170, (250, 252, 255))]
ROCK = [[(0, (18, 20, 30)), (45, (48, 52, 66)), (90, (92, 98, 114)), (140, (146, 152, 166)), (200, (202, 208, 218))],
        [(0, (20, 20, 28)), (45, (54, 54, 64)), (90, (102, 102, 110)), (140, (156, 156, 160)), (200, (210, 210, 210))],
        [(0, (24, 20, 24)), (45, (62, 56, 58)), (90, (116, 106, 102)), (140, (170, 160, 150)), (200, (220, 212, 200))],
        [(0, (26, 20, 22)), (45, (68, 58, 54)), (90, (124, 110, 98)), (140, (178, 164, 146)), (200, (226, 214, 196))]]
GREEN = {'': [(30, (44, 66, 40)), (80, (82, 116, 56)), (120, (112, 148, 70)), (170, (158, 188, 100))], '_a': [(30, (74, 56, 34)), (80, (134, 106, 50)), (120, (170, 140, 66)), (170, (208, 180, 104))]}
GREEN['_w'] = [(30, (52, 62, 56)), (80, (92, 106, 88)), (120, (122, 136, 112)), (170, (160, 172, 146))]
ALT = {'': (0.86, 0.36, 0.06, 0.0), '_a': (0.90, 0.48, 0.16, 0.05), '_w': (1.2, 1.2, 0.88, 0.80)}
grass = [cut(lev, x, y) for x in (64, 96) for y in (64, 96)]; speck = [cut(lev, 1216 + 32 * i, 896 + 32 * j) for i in range(10) for j in range(8)]
dirt = [cut(lev, 1824 + 32 * i, 928 + 32 * j) for i in range(2) for j in range(5)]
wat = [cut(lev, 128 * i + 32 * a, 1888 + 32 * b) for i in range(4) for a in (1, 2) for b in (0, 1)]
level = np.zeros((H, W), 'uint8')                       # 0 the head .. 3 the foot
for k, l in enumerate(LIPS): level[yy >= l[None, :]] = k + 1
wall = np.zeros((H, W), bool)
for l in LIPS: wall |= (yy >= l[None, :] - 6) & (yy < l[None, :] + FACE)
d = np.full((H, W), 1e9, 'float32')
for pl in PATHS:
    for a, b in zip(pl, pl[1:]): d = np.minimum(d, seg_d(*a, *b))
wob = noise(W, H, 48, 11) * 16 - 8 + noise(W, H, 14, 12) * 6
beck = (np.abs(xx - BECK) < 44 + wob * 0.5) & (yy > BFOOT - 4) & (yy < POOL[1])
pool = ((xx - POOL[0]) / POOL[2]) ** 2 + ((yy - POOL[1]) / POOL[3]) ** 2 < 1 + wob / 90
out = seg_d(1400, 1470, 1640, 1560) < 34 + wob * 0.6
n = noise(W, H, 96, 5) * 0.62 + noise(W, H, 28, 6) * 0.26 + grain(W, H, 7) * 0.12
n2 = noise(W, H, 70, 25) * 0.65 + noise(W, H, 22, 26) * 0.35
near = np.zeros((H, W), bool)
for l in LIPS: near |= (yy >= l[None, :] + FACE) & (yy < l[None, :] + FACE + 40)
near |= (yy > BFOOT - 6) & (yy < BFOOT + 36)
def pack(sea):
    gr = GREEN[sea]; g = fill([recol(t, gr, ROCK[2]) for t in grass * 6 + speck], 2)
    # bare stony ground, more of it the higher you are
    st = fill(dirt, 3).astype('float32'); sl = lum(st)
    for k in range(4):
        m = (level == k) & (n2 + near * 0.07 > (0.44, 0.50, 0.62, 0.70)[k]); c = ramp(sl, [(40, tuple(int(v * .62) for v in ROCK[k][2][1])), (110, tuple(int(v * 1.12) for v in ROCK[k][2][1])), (170, ROCK[k][3][1])]).astype('uint8'); g[m, :3] = c[m]
        e = m & ~up(m, 2); paint(g, e, ROCK[k][1][1], 0.35)
    r = np.random.RandomState(9)
    for i in range(1300):                              # chippings
        x, y = int(r.randint(4, W - 12)) // 2 * 2, int(r.randint(300, H - 8)) // 2 * 2; k = level[y, x]
        if n2[y, x] < 0.5: continue
        w = int(r.choice([4, 6, 8])); g[y:y + 4, x:x + w, :3] = ROCK[k][3][1]; g[y + 4:y + 6, x:x + w, :3] = ROCK[k][1][1]
    if sea != '_w':                                    # heather, in drifts, on the middle terraces
        hm = noise(W, H, 54, 31) * 0.7 + noise(W, H, 16, 32) * 0.3
        C = [(92, 58, 104), (142, 88, 150), (188, 128, 188)] if sea == '' else [(92, 52, 62), (148, 82, 78), (190, 122, 100)]
        for i in range(5200):
            x, y = int(r.randint(8, W - 12)) // 2 * 2, int(r.randint(620, 1740)) // 2 * 2; k = level[y, x]
            if hm[y, x] < (9, 0.60, 0.63, 0.70)[k] or d[y, x] < 44 or wall[y, x] or beck[y, x]: continue
            g[y, x:x + 2, :3] = C[2]; g[y + 2:y + 4, x - 2:x + 4, :3] = C[1]; g[y + 4:y + 6, x - 2:x + 4, :3] = C[0]
    # snow
    sn = fill([recol(t, SNOW, SNOW) for t in grass], 1); a = np.zeros((H, W), 'float32')
    for k in range(4): a[level == k] = ALT[sea][k]
    a = a + near * 0.06; m = n < a; g[m] = sn[m]; paint(g, m & ~up(m, 4), (168, 190, 222), 0.85); paint(g, ~m & dn(m, 4), (40, 48, 56), 0.35)
    # the trodden way
    pw = 25 + noise(W, H, 40, 8) * 16 + grain(W, H, 9) * 6 - 11; pm = d < pw
    for k in range(4):
        q = pm & (level == k); c = ramp(sl, [(40, [(74, 70, 74), (84, 76, 72), (96, 78, 62), (104, 80, 58)][k]), (110, [(142, 134, 130), (152, 140, 126), (166, 142, 112), (176, 146, 106)][k]), (170, [(188, 180, 172), (196, 184, 166), (208, 184, 150), (216, 188, 144)][k])]).astype('uint8'); g[q, :3] = c[q]
    paint(g, pm & ~dn(pm, 3), (66, 60, 60), 0.55); paint(g, ~pm & dn(pm, 3), (60, 62, 56), 0.25)
    im = Image.fromarray(g); q = ImageDraw.Draw(im)
    # the walls, a column at a time
    rnd = random.Random(110); snowy = [True, sea == '_w', sea == '_w']
    for k, l in enumerate(LIPS):
        blk = recol(cut(lev, 0, 0, 192, 288), SNOW if snowy[k] else gr, ROCK[k + (k > 0)] if k < 2 else ROCK[3])
        for x in range(0, W, 32):
            t = int(l[x]); c = 32 * rnd.randrange(1, 5); i = 32 * (1 + (x // 32) % 4)
            for sy, dy in ((160, -32), (192, 0), (224, 32), (224, 64), (256, 96)):
                if dy < 0 and any(kk == k + 1 and abs(x + 16 - sx) < 40 for sx, kk in STEPS): continue
                p = cut(blk, c if sy < 224 else i, sy); im.paste(p, (x, t + dy), p)
    g = np.asarray(im).copy(); wl = np.zeros((H, W), bool)
    for l in LIPS:
        m = (yy >= l[None, :]) & (yy < l[None, :] + FACE); wl |= m
        for i in range(12): e = dn(m, 2 * (i + 1)) & ~dn(m, 2 * i) & ~m if i else dn(m, 2) & ~m; paint(g, e, (26, 28, 44), 0.42 * (1 - i / 12.0))
        for x, y in [(x, 0) for x in range(32, W, 32) if l[x] != l[x - 1]]:       # where the edge steps, one side is in shadow
            hi, lo = sorted((int(l[x]), int(l[x - 1]))); s = -1 if l[x] < l[x - 1] else 1; a_ = x if s < 0 else x - 6
            m2 = (xx >= a_ - (0 if s < 0 else 0)) & (xx < a_ + 6) & (yy >= hi) & (yy < lo + FACE); paint(g, m2, (24, 24, 34), 0.5)
    # the back of the pass, and the peaks past it
    blk = recol(cut(lev, 0, 0, 192, 288), SNOW, ROCK[0]); im = Image.fromarray(g)
    for x in range(0, W, 32):
        c = 32 * rnd.randrange(1, 5); i = 32 * (1 + (x // 32) % 4); y0 = BACK + (0, 16, 0, -16, 0, 16)[(x // 128) % 6]
        p = cut(blk, c, 160); im.paste(p, (x, y0 - 32), p); im.paste(cut(blk, c, 192), (x, y0))
        for y in range(y0 + 32, BFOOT - 32, 32): im.paste(cut(blk, i, 224), (x, y))
        p = cut(blk, i, 256); im.paste(cut(blk, i, 224), (x, BFOOT - 40)); im.paste(p, (x, BFOOT - 32), p)
    g = np.asarray(im).copy()
    for i in range(12): paint(g, (yy >= BFOOT + 2 * i) & (yy < BFOOT + 2 * i + 2), (28, 34, 58), 0.42 * (1 - i / 12.0))
    lay = lambda f: Image.open(GLAC + '/' + f).convert('RGBA'); one = None
    for f in ('sky_lightened.png', 'clouds_bg.png', 'glacial_mountains.png'):
        i = lay(f); s = 2 if i.width < 700 else 1; i = i.resize((i.width * s, i.height * s), 0); one = one or Image.new('RGBA', i.size); one.alpha_composite(i)
    top = max(0, int(one.height * 0.40) - 96); sky = Image.new('RGBA', (W, 200))
    for x in range(0, W, one.width): sky.paste(one.crop((0, top, one.width, top + 200)), (x, 0))
    ed = np.array([BACK + (0, 16, 0, -16, 0, 16)[(x // 128) % 6] - 26 for x in range(W)], 'float32') + noise(W, 8, 24, 13)[0] * 8; ed = (ed // 2 * 2)[None, :]
    sm = np.zeros((H, W), bool); sm[:200] = yy[:200] < ed; g[:200][sm[:200]] = np.asarray(sky)[sm[:200]]; paint(g, ~sm & dn(sm, 6), (255, 255, 255), 0.9)
    # water
    wm = (beck | pool | out) & ~wl; w = fill(wat, 4).astype('float32'); c = ramp(lum(w), [(50, (44, 88, 122)), (85, (84, 146, 172)), (120, (204, 232, 240))]).astype('uint8'); g[wm, :3] = c[wm]
    paint(g, wm & ~dn(wm, 8), (40, 78, 112), 0.7); paint(g, wm & ~dn(wm, 3), (20, 26, 40), 0.9)
    for k_ in (up(wm, 3), np.roll(wm, 3, 1), np.roll(wm, -3, 1)): paint(g, wm & ~k_, (214, 236, 244), 0.75)
    im = Image.fromarray(g); q = ImageDraw.Draw(im)
    # steps
    for sx, k in STEPS:
        t = int(LIPS[k - 1][sx]); R = ROCK[k]; s = recol(cut(lev, 640, 1008, 128, 110), SNOW, [(0, R[1][1]), (60, R[2][1]), (120, tuple(min(255, int(v * 1.08)) for v in R[3][1])), (170, R[4][1])])
        im.paste(s.crop((0, 0, 128, 66)), (sx - 64, t - 8)); im.paste(s.crop((0, 32, 128, 110)), (sx - 64, t + 58))
        for ex in (sx - 71, sx + 63): q.rectangle([ex, t - 12, ex + 7, t + FACE + 6], fill=R[1][1]); q.rectangle([ex + 1, t - 12, ex + 3, t + FACE + 6], fill=R[3][1])
    # rails out of the mine, and the little top bridge
    WD = [(56, 38, 26), (98, 66, 42), (138, 96, 60), (180, 134, 86)]
    for y in range(296, 372, 14): q.rectangle([776, y, 823, y + 6], fill=WD[1]); q.rectangle([776, y, 823, y + 1], fill=WD[3]); q.rectangle([776, y + 6, 823, y + 7], fill=WD[0])
    for x in (784, 812): q.rectangle([x, 292, x + 3, 374], fill=(196, 202, 214)); q.rectangle([x + 4, 292, x + 5, 374], fill=(52, 50, 60))
    q.rectangle([1226, 374, 1354, 434], fill=(30, 26, 32))
    for x in range(1228, 1352, 12): q.rectangle([x, 378, x + 9, 428], fill=WD[2]); q.rectangle([x, 378, x + 9, 380], fill=WD[3]); q.rectangle([x + 8, 380, x + 9, 428], fill=WD[1])
    for y in (372, 428): q.rectangle([1222, y, 1358, y + 6], fill=WD[1], outline=(30, 26, 32)); q.rectangle([1223, y + 1, 1357, y + 2], fill=(240, 246, 252) if sea == '_w' else WD[3])
    # flagstones round the shrine and in front of the guild
    r = random.Random(4)
    for cx, cy, rx, ry in ((780, 706, 84, 34), (250, 1084, 130, 34)):
        for y in range(cy - ry, cy + ry, 14):
            for x in range(cx - rx + r.randrange(0, 12), cx + rx, 26):
                if ((x + 11 - cx) / rx) ** 2 + ((y + 5 - cy) / ry) ** 2 > 1 or r.random() < 0.12: continue
                k = level[y, x]; w_ = r.randrange(18, 24); q.rectangle([x, y, x + w_, y + 11], fill=ROCK[k][3][1] if sea != '_w' else (214, 222, 234)); q.rectangle([x, y + 10, x + w_, y + 11], fill=ROCK[k][1][1]); q.rectangle([x, y, x + w_, y + 1], fill=ROCK[k][4][1])
    im.convert('RGB').quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/pass_ground%s.png' % sea, optimize=False)
for s in ('', '_a', '_w'): pack(s)

# ================================================================ sprites
O = (30, 26, 32, 255); W_ = [(56, 38, 26, 255), (98, 66, 42, 255), (138, 96, 60, 255), (180, 134, 86, 255)]; BR = [(92, 60, 24, 255), (150, 104, 40, 255), (204, 156, 64, 255), (250, 222, 140, 255)]
spr = {}; x2 = lambda i: i.resize((i.width * 2, i.height * 2), 0)
def half(w, h): i = Image.new('RGBA', (w, h)); return i, ImageDraw.Draw(i)
def bridge(gone):
    im, q = half(76, 44); r = random.Random(3)
    for i, x in enumerate(range(4, 72, 6)):
        if i in gone: continue
        dy = r.randrange(-1, 2) if gone else 0; q.rectangle([x, 10 + dy, x + 4, 34 + dy], fill=W_[2], outline=O); q.line([(x + 1, 11 + dy), (x + 1, 33 + dy)], fill=W_[3]); q.line([(x + 4, 12 + dy), (x + 4, 33 + dy)], fill=W_[1])
    for y in (5, 33):
        for x in (1, 70): q.rectangle([x, y - 4, x + 4, y + 9], fill=W_[1], outline=O); q.line([(x + 1, y - 3), (x + 1, y + 8)], fill=W_[3])
        if not gone: q.rectangle([3, y, 72, y + 2], fill=W_[2], outline=O); q.line([(4, y), (71, y)], fill=W_[3])
        else: q.line([(5, y), (18, y + 5), (24, y + 9)], fill=(150, 130, 100, 255)); q.line([(70, y), (58, y + 4), (52, y + 9)], fill=(150, 130, 100, 255))
    return x2(im)
spr['mp_bridge'] = bridge([]); spr['mp_broken'] = bridge([3, 4, 5, 6, 7, 8])
im, q = half(34, 40); q.line([(15, 18), (6, 38)], fill=O, width=4); q.line([(15, 18), (25, 38)], fill=O, width=4); q.line([(15, 18), (6, 37)], fill=W_[2], width=2); q.line([(15, 18), (25, 37)], fill=W_[1], width=2); q.line([(15, 18), (15, 36)], fill=O, width=3); q.line([(15, 18), (15, 35)], fill=W_[3], width=1)
q.polygon([(2, 13), (24, 4), (27, 11), (4, 18)], fill=BR[1], outline=O); q.line([(4, 13), (24, 5)], fill=BR[3]); q.line([(5, 15), (25, 7)], fill=BR[2]); q.polygon([(24, 3), (30, 0), (33, 9), (27, 12)], fill=BR[2], outline=O); q.line([(26, 4), (30, 2)], fill=BR[3]); q.rectangle([12, 14, 18, 19], fill=BR[0], outline=O); spr['mp_glass'] = x2(im)
im, q = half(22, 62); q.rectangle([4, 3, 6, 61], fill=W_[1], outline=O); q.line([(5, 4), (5, 60)], fill=W_[3]); q.ellipse([3, 0, 7, 4], fill=BR[2], outline=O); q.rectangle([4, 7, 19, 8], fill=W_[2], outline=O)
q.polygon([(7, 9), (19, 9), (19, 34), (13, 29), (7, 34)], fill=(46, 96, 88, 255), outline=O); q.line([(8, 10), (8, 32)], fill=(92, 150, 134, 255)); q.line([(18, 10), (18, 32)], fill=(28, 62, 60, 255)); q.line([(13, 13), (13, 24)], fill=BR[3], width=2); q.line([(10, 16), (16, 16)], fill=BR[2], width=2); spr['mp_banner'] = x2(im)
sheet = Image.new('RGBA', (512, 260)); x = y = sh = 0; rects = {}
for k, im in sorted(spr.items(), key=lambda t: -t[1].height):
    im = im.crop(im.getbbox())
    if x + im.width + 2 > 512: x, y, sh = 0, y + sh + 2, 0
    sheet.paste(im, (x, y)); rects[k] = [x, y, im.width, im.height]; x += im.width + 2; sh = max(sh, im.height)
sheet.crop((0, 0, 512, y + sh)).save(OUT + '/pass.png')
p = OUT + '/atlas.json'; at = json.load(open(p))
for k in [k for k, v in at.items() if v['f'] == 'pass.png']: del at[k]
for k, r in rects.items(): assert k not in at, k; at[k] = {'f': 'pass.png', 'r': r}
json.dump(at, open(p, 'w'), separators=(',', ':')); print(rects)
