#!/usr/bin/env python3
"""Bakes the Lost Temple (v2.3): art/temple_ground.png (summer; _a autumn, _w winter: the whole map, forecourt and all), art/room_totems.png (the Hall of Totems) and art/temple.png (the lamp hall's front, the
keepers and stumps in the temple's own stone; tm_* in the atlas).
  python3 -I tools/bake_temple.py <project/art>
Craftland's paving, turf and rock recoloured, and the same builders' ruins as Sunken Hollow, dry. The shapes have to stay
in step with world_temple.gd."""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
A = sys.argv[1]; at = json.load(open(A + '/atlas.json')); lev = Image.open(A + '/cl_lev.png').convert('RGBA')
cut = lambda im, x, y, w=32, h=32: im.crop((x, y, x + w, y + h))
def lum(a): return a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
def ramp(l, st): return np.stack([np.interp(l, [s[0] for s in st], [s[1][k] for s in st]) for k in range(3)], -1)
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2
    g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC); return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0
def fill(w, h, tiles, st, seed):
    r = random.Random(seed); im = Image.new('RGBA', (w, h))
    for y in range(0, h, 32):
        for x in range(0, w, 32): im.paste(r.choice(tiles), (x, y))
    return ramp(lum(np.asarray(im).astype('float32')), st)
def paint(g, m, c, k=1.0): g[m, :3] = g[m, :3] * (1 - k) + np.array(c, 'float32') * k
def dn(m, n): o = np.zeros_like(m); o[n:] = m[:-n]; return o
def up(m, n): o = np.zeros_like(m); o[:-n] = m[n:]; return o
def edge(m, n=2): return m & ~(dn(m, n) & up(m, n) & np.roll(m, n, 1) & np.roll(m, -n, 1))
def pc(k):
    a = at[k]; x, y, w, h = a['r']; return Image.open(A + '/' + a['f']).convert('RGBA').crop((x, y, x + w, y + h))
grass = [cut(lev, x, y) for x in (64, 96) for y in (64, 96)]; speck = [cut(lev, 1216 + 32 * i, 896 + 32 * j) for i in range(10) for j in range(8)]
pave = [cut(lev, 1600 + 32 * i, 320 + 32 * j) for i in range(3) for j in range(3)]
STONE = [(0, (30, 26, 42)), (45, (66, 58, 82)), (90, (112, 102, 128)), (140, (160, 150, 172)), (200, (212, 204, 218))]
PALE = [(0, (38, 32, 50)), (45, (84, 74, 98)), (90, (142, 130, 152)), (140, (188, 178, 194)), (200, (234, 226, 234))]
MOSS = {'': [(30, (30, 52, 40)), (80, (50, 84, 54)), (120, (76, 114, 62)), (170, (124, 158, 88))], '_a': [(30, (56, 46, 34)), (80, (94, 82, 44)), (120, (128, 110, 52)), (170, (176, 152, 82))], '_w': [(30, (104, 120, 150)), (80, (168, 184, 208)), (120, (206, 218, 232)), (170, (240, 246, 252))]}
L = [(44, 38, 58), (74, 66, 92), (110, 100, 128), (150, 140, 164), (204, 196, 210)]        # the wall's own five
CARVE = (30, 24, 42)
def blocks(q, x0, y0, x1, y1, seed, moss, s=16, w=36):                             # a coursed wall face, lit from above
    r = random.Random(seed); q.rectangle([x0, y0, x1 - 1, y1 - 1], fill=L[0])
    for j, y in enumerate(range(y0, y1, s)):
        x = x0 - (j % 2) * w // 2
        while x < x1:
            bw = w + r.choice((-8, 0, 0, 8)); a, b = max(x0, x), min(x1, x + bw) - 3; t = (y - y0) / max(1, y1 - y0); c = L[2] if r.random() < .7 else L[1]
            c = tuple(int(v * (1.06 - .34 * t)) for v in c); e = min(y1, y + s) - 3
            if b > a + 2 and e > y + 3: q.rectangle([a, y, b, e], fill=c); q.rectangle([a, y, b, y + 1], fill=tuple(min(255, int(v * 1.28)) for v in c)); q.rectangle([a, e - 1, b, e], fill=tuple(int(v * .8) for v in c))
            if b > a + 14 and e > y + 10 and r.random() < .22: u = r.randrange(a + 4, b - 6) // 2 * 2; q.line([(u, y + 4), (u + 4, y + 8), (u + 2, e)], fill=L[0], width=2)
            x += bw
    for x in range(x0, x1, 2):                                                    # what's growing over the top of it
        h = int(6 + 16 * abs(math.sin(x * .021 + seed)) * r.random() + (18 if r.random() < .05 else 0)); m = moss[2][1] if x % 6 else moss[1][1]
        if math.sin(x * .013 + seed * 2) > -.35: q.rectangle([x, y0 - 4, x + 1, y0 + h // 2 * 2], fill=m); q.rectangle([x, y0 - 4, x + 1, y0 - 3], fill=moss[3][1])
def cap(q, x0, y0, x1, y1, seed, w=40):                                            # the top of a wall, from above
    r = random.Random(seed); q.rectangle([x0, y0, x1 - 1, y1 - 1], fill=L[0]); vert = y1 - y0 > x1 - x0
    p = y0 if vert else x0
    while p < (y1 if vert else x1):
        n = w + r.choice((-10, 0, 8)); c = L[3] if r.random() < .6 else tuple((a + b) // 2 for a, b in zip(L[2], L[3]))
        b = [x0 + 2, p, x1 - 3, min(y1, p + n) - 3] if vert else [p, y0 + 2, min(x1, p + n) - 3, y1 - 3]
        if b[3] > b[1] + 1 and b[2] > b[0] + 1: q.rectangle(b, fill=c); q.rectangle([b[0], b[1], b[2], b[1] + 1], fill=L[4])
        p += n

# ================================================================ the temple's whole map, 2560 x 1792 (v3.0). Everything's
# measured from the corner of the walled part, which is at (LX, LY) on it
LX, LY, W, H = 700, 360, 2560, 1792
yy, xx = np.mgrid[0:H, 0:W].astype('float32'); xx -= LX; yy -= LY
CIR = [(434, 220), (1154, 220), (1154, 780), (434, 780)]; AX = 794; MID = 508                # the axis and the avenue's middle
def seg(ax, ay, bx, by):
    vx, vy = bx - ax, by - ay; t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / (vx * vx + vy * vy), 0, 1); return np.hypot(xx - ax - vx * t, yy - ay - vy * t)
n1, n2, n3 = noise(W, H, 90, 5), noise(W, H, 26, 6), noise(W, H, 8, 7)
rag = (n2 - .5) * 26 + (n3 - .5) * 14
solid = np.full((H, W), 1e9, 'float32')                                             # how far outside the paving, in px
def add(d): global solid; solid = np.minimum(solid, d)
add(np.maximum(np.abs(yy - MID) - 76, np.maximum(-(xx + 90), xx - 1560)))                 # the avenue
add(np.maximum(np.abs(xx - AX) - 84, np.maximum(150 - yy, yy - 760)))               # the axis, lamp hall to drowned stair
add(np.maximum(np.abs(xx - AX) - 210, np.maximum(130 - yy, yy - 236)))              # its forecourt
add(np.hypot(xx - AX, (yy - MID) * 1.12) - 168)                                      # the altar court
add(np.hypot(xx - 1484, yy - MID) - 128)                                            # the keepers' court
for cx, cy in CIR:
    add(np.hypot(xx - cx, yy - cy) - 158); add(np.maximum(np.abs(xx - cx) - 46, np.maximum(min(cy, MID) - yy, yy - max(cy, MID))))
add(np.maximum(np.abs(xx - AX) - 50, np.maximum(700 - yy, yy - 1112)))              # on down to the still pool, and round it
PX, PY, PW, PH = AX, 1195, 230, 55
add(np.maximum(np.abs(xx - PX) - PW - 46, np.abs(yy - PY) - PH - 44) + 8)
add(seg(-720, 500, -470, 516) - 34); add(seg(-470, 516, -270, 508) - 40)              # the road in from the farm
add(seg(-460, 520, -478, 720) - 26); add(seg(-478, 720, -430, 900) - 26); add(np.hypot((xx + 400) / 1.6, yy - 970) - 84)     # and the masons' yard, off it
# how far outside anywhere you can walk (tm_d in world_temple.gd): the wood closes in from there
walk = np.maximum(np.maximum(64 - xx, xx - 1612), np.maximum(78 - yy, yy - 982))
def wa(d): global walk; walk = np.minimum(walk, d)
wa(np.maximum(np.maximum(-280 - xx, xx - 80), np.maximum(300 - yy, yy - 584)))
for q in ((-760, 500, -470, 516), (-470, 516, -270, 508)): wa(seg(*q) - 62)
for q in ((-460, 520, -478, 720), (-478, 720, -430, 900), (AX, 900, AX, 1080)): wa(seg(*q) - 54)
wa((np.hypot((xx + 400) / 220, (yy - 970) / 140) - 1) * 140); wa((np.hypot((xx - AX) / 440, (yy - 1195) / 180) - 1) * 180)
def bake(sea):
    mo = MOSS[sea]; g = fill(W, H, grass * 6 + ([] if sea == '_w' else speck), mo, 2)
    paint(g, n1 > .58, mo[1][1], .22); old = (n1 * .6 + n2 * .4 > .60) & (solid > 14) & (walk < 30); st = fill(W, H, pave, STONE, 3)
    g[old] = (st * .80 + np.array(mo[1][1]) * .20)[old]; paint(g, edge(old), mo[0][1], .5)       # slabs still showing through
    pm = solid + rag * .8 < 0; pa = fill(W, H, pave, PALE, 4); g[pm] = pa[pm]
    paint(g, edge(pm, 2), L[0], .75); paint(g, dn(pm, 4) & ~pm, (20, 16, 30), .38)
    mossy = pm & (n1 * .5 + n2 * .5 > .70); g[mossy] = (g * .45 + np.array(mo[2][1]) * .55)[mossy]
    # a lighter runner down the avenue and up the axis, edged
    run = ((np.abs(yy - MID) < 40) & (xx < 1484)) | ((np.abs(xx - AX) < 40) & (yy > 150) & (yy < 690)); run &= pm & ~mossy; g[run] = np.minimum(255, g[run] * 1.10 + 6)
    # rings: the altar court, and a sill round each circle and the keepers' court
    for (cx, cy, r, sq) in [(AX, MID, 146, 1.12), (AX, MID, 104, 1.12), (1484, MID, 108, 1.0)] + [(c[0], c[1], 138, 1.0) for c in CIR]:
        d = np.abs(np.hypot(xx - cx, (yy - cy) * sq) - r); paint(g, (d < 5) & pm, L[1], .8); paint(g, (d < 2) & pm, L[4], .75)
        a = np.arctan2((yy - cy) * sq, xx - cx) * 24 / math.tau; paint(g, (d < 5) & pm & (np.abs(a - np.round(a)) < .06), L[0], .8)
    # the channels: cut from each circle to the altar. The code fills them with light (TM_CHAN)
    ch = np.full((H, W), 1e9, 'float32')
    for i, (cx, cy) in enumerate(CIR):
        y = MID - 14 if cy < MID else MID + 14; e = AX - 62 if cx < AX else AX + 62
        ch = np.minimum(ch, np.minimum(seg(cx, cy + (112 if cy < MID else -112), cx, y), seg(cx, y, e, y)))
    paint(g, (ch < 7) & (solid < 4), L[3], .85); paint(g, (ch < 5) & (solid < 4), CARVE, .95)
    # shade: dark towards the edges of the wood, lighter down the middle
    v = np.clip(1 - (walk + 30 + (n2 - .5) * 40) / 130, 0, 1); v = np.round(v * 7) / 7; g[..., :3] *= (.46 + .54 * v)[..., None]
    # the still pool: a dressed rim, two steps down, and dark water
    ex = np.maximum(np.abs(xx - PX) - PW, np.abs(yy - PY) - PH); nt = (np.round(xx / 40) * 40 - xx)
    paint(g, ex < 16, L[0]); paint(g, ex < 13, L[3]); paint(g, (ex < 13) & (np.abs(nt) < 2), L[1]); paint(g, (ex > 9) & (ex < 13) & (yy < PY), L[4]); paint(g, ex < 2, L[1]); paint(g, ex < -4, L[0])
    wt = ex < -6; dp = np.clip((-ex - 6) / 44, 0, 1) + (n2 - .5) * .3 + (n3 - .5) * .12; dp = np.floor(np.clip(dp, 0, .99) * 5).astype(int)
    ice = [(150, 176, 206), (166, 192, 218), (182, 206, 228), (196, 216, 236), (208, 226, 242)]; deep = [(58, 98, 112), (44, 82, 100), (34, 66, 88), (26, 52, 76), (20, 42, 64)]
    g[wt, :3] = np.array(ice if sea == '_w' else deep, 'float32')[dp[wt]]
    im = Image.fromarray(np.dstack([g.clip(0, 255), np.full((H, W), 255.0)]).astype('uint8')); big = im; im = big.crop((LX, LY, LX + 1624, LY + 990)); q = ImageDraw.Draw(im); w0, h0 = im.size
    # the north wall, standing at three heights; the hall's front covers the middle of it
    for x0, x1, t in ((0, 190, 0), (190, 330, 22), (330, 560, 0), (560, 1030, 0), (1030, 1200, 0), (1200, 1330, 30), (1330, 1500, 8), (1500, w0, 34)):
        if t: im.paste(Image.new('RGBA', (x1 - x0, t), tuple(mo[1][1]) + (255,)), (x0, 0)); q.rectangle([x0, 0, x1, t], fill=tuple(int(c * .7) for c in mo[1][1]))
        cap(q, x0, t, x1, t + 14, x0 + 3); blocks(q, x0, t + 14, x1, 84, x0 % 7 + 1, mo)
    a = np.asarray(im).astype('float32').copy()
    for i in range(12): a[84 + 2 * i:86 + 2 * i, :, :3] *= 1 - .42 * (1 - i / 12)
    im = Image.fromarray(a.astype('uint8')); q = ImageDraw.Draw(im)
    # five lanterns cut in the wall, either side: the same picture as the choir's
    for s in (-1, 1):
        for i in range(4):
            x = AX + s * (250 + i * 26); q.rectangle([x - 7, 40, x + 7, 60], fill=CARVE); q.rectangle([x - 3, 34, x + 3, 40], fill=CARVE); q.rectangle([x - 4, 46, x + 4, 56], fill=L[3])
    # the west wall, with the gate through it
    for y0, y1 in ((0, 420), (596, h0)): cap(q, 8, y0, 56, y1, y0 + 9, 44); q.rectangle([56, y0, 63, y1], fill=(24, 20, 34)); q.rectangle([0, y0, 7, y1], fill=(24, 20, 34))
    blocks(q, 8, 406, 56, 436, 4, mo)
    big.paste(im, (LX, LY))

    # ============================================================ the forecourt, outside the gate
    w, h = 416, 420; Y, X = np.mgrid[0:h, 0:w].astype('float32'); k1, k2 = noise(w, h, 24, 8), noise(w, h, 8, 9)
    g = fill(w, h, pave, PALE, 6); d = np.maximum(np.abs(Y - 180) - 62, 26 - X); m = d + (k1 - .5) * 30 + (k2 - .5) * 12 < 0
    far = X > 276; m &= ~far | (np.abs(Y - 180) < 62); al = np.where(m, 255, 0).astype('float32')
    paint(g, edge(m), L[0], .75); gm = m & (k1 * .5 + k2 * .5 > .66); g[gm] = (g * .4 + np.array(mo[2][1]) * .6)[gm]
    run = m & (np.abs(Y - 180) < 32) & ~gm; g[run] = np.minimum(255, g[run] * 1.08 + 5)
    k = np.clip((X - 300) / 110, 0, 1); g *= (1 - .86 * k)[..., None]               # and in under the trees, into the dark
    fl = far & (np.abs(Y - 190) < 110) & (al == 0); g[fl] = np.array((20, 26, 28)); al[fl] = (230 * np.clip((110 - np.abs(Y - 190)) / 40, 0, 1))[fl]
    im = Image.fromarray(np.dstack([g.clip(0, 255), al]).astype('uint8')); q = ImageDraw.Draw(im)
    for x0, x1, t in ((14, 52, 40), (52, 330, 14)): cap(q, x0, t, x1, t + 14, x0); blocks(q, x0, t + 14, x1, 118, 3 + x0 % 5, mo)
    for x0, x1, t in ((70, 168, 246), (196, 330, 238)): cap(q, x0, t, x1, t + 12, x0); blocks(q, x0, t + 12, x1, 272, 6, mo, 14, 30)
    for i in range(4): x = 116 + i * 26; q.ellipse([x - 11, 52, x + 11, 74], fill=L[3]); q.ellipse([x - 9, 54, x + 9, 72], fill=CARVE)      # TM_DISCS
    q.rectangle([100, 82, 210, 85], fill=L[3]); q.rectangle([100, 86, 210, 87], fill=L[0])
    a = np.asarray(im).copy()
    for (yb, xa, xb) in ((118, 14, 330), (272, 70, 330)):
        for i in range(9):
            s = a[yb + 2 * i:yb + 2 * i + 2, xa:xb]; o = s[..., 3:4] / 255.0; kk = .46 * (1 - i / 9); s[..., :3] = np.where(o > 0, s[..., :3] * (1 - kk), np.array((18, 22, 30))); s[..., 3] = np.maximum(s[..., 3], int(255 * kk))
    big.alpha_composite(Image.fromarray(a).crop((0, 0, 276, 420)), (LX - 276, LY + 320))
    big.convert('RGB').quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(A + '/temple_ground%s.png' % sea)
for s in ('', '_a', '_w'): bake(s)

# ================================================================ the Hall of Totems (one screen; the floor is 280..1000 x 300..590)
def slabs(w, h, a, b, seed, s=32):
    r = random.Random(seed); im = Image.new('RGBA', (w, h)); q = ImageDraw.Draw(im)
    for j, y in enumerate(range(0, h, s)):
        for x in range(-(j % 2) * s, w, s * 2):
            k = r.random(); c = tuple(int(a[i] * (1 - k) + b[i] * k) for i in range(3)); q.rectangle([x, y, x + s * 2 - 1, y + s - 1], fill=tuple(int(v * .66) for v in c)); q.rectangle([x, y, x + s * 2 - 3, y + s - 3], fill=c); q.rectangle([x, y, x + s * 2 - 3, y + 1], fill=tuple(min(255, int(v * 1.14)) for v in c))
    return im
im = Image.new('RGBA', (1280, 720), (12, 9, 18, 255)); q = ImageDraw.Draw(im)
q.rectangle([230, 122, 1050, 652], fill=L[0]); blocks(q, 256, 134, 1024, 268, 5, [(0, (52, 46, 66))] * 4, 22, 52)
im.paste(slabs(768, 372, (92, 82, 108), (108, 98, 124), 4), (256, 268)); q = ImageDraw.Draw(im)
q.rectangle([256, 262, 1024, 269], fill=L[3]); q.rectangle([256, 268, 1024, 271], fill=L[0])
for i in range(4):                                                                   # four niches, one a totem (TH_AT)
    x = 400 + i * 160; q.rectangle([x - 50, 146, x + 50, 262], fill=L[3]); q.rectangle([x - 46, 176, x + 46, 262], fill=CARVE); q.pieslice([x - 46, 150, x + 46, 206], 180, 360, fill=CARVE)
    for k in range(5): q.rectangle([x - 40 + k * 4, 238 - k * 6, x + 40 - k * 4, 262], fill=(34 + k * 3, 27 + k * 3, 48 + k * 4))
    q.rectangle([x - 58, 256, x + 58, 268], fill=L[4]); q.rectangle([x - 58, 264, x + 58, 268], fill=L[2])
for x in (320, 480, 640, 800, 960): q.rectangle([x - 11, 134, x + 11, 262], fill=L[2]); q.rectangle([x - 11, 134, x - 7, 262], fill=L[4]); q.rectangle([x + 7, 134, x + 11, 262], fill=L[1]); q.rectangle([x - 15, 134, x + 15, 142], fill=L[4]); q.rectangle([x - 15, 254, x + 15, 264], fill=L[3])
s = Image.new('RGBA', (180, 100)); sq = ImageDraw.Draw(s)                              # a ring in the floor, its quarters to the four
for c, k in ((L[4], 0), (CARVE, 3), ((84, 74, 100), 6), (L[3], 26), (CARVE, 29), ((70, 62, 88), 32)): sq.ellipse([k, k * .55, 179 - k, 99 - k * .55], fill=c + (255,))
for k in range(4): a = math.pi / 4 + k * math.pi / 2; sq.line([(90 + 58 * math.cos(a), 50 + 32 * math.sin(a)), (90 + 86 * math.cos(a), 50 + 47 * math.sin(a))], fill=L[4] + (255,), width=2)
im.alpha_composite(s.resize((360, 200), 0), (460, 344))
a = np.asarray(im).astype('float32').copy(); Y, X = np.mgrid[0:720, 0:1280]
a[..., :3] *= np.clip(1.10 - ((X - 640) / 620.0) ** 2 * .62 - (np.clip(Y - 430, 0, 400) / 300.0) ** 2 * .5, .3, 1.1)[..., None]
im = Image.fromarray(a.clip(0, 255).astype('uint8')); q = ImageDraw.Draw(im); q.rectangle([592, 612, 688, 652], fill=(40, 34, 54)); q.rectangle([600, 616, 680, 640], fill=(196, 186, 206)); q.rectangle([600, 628, 680, 630], fill=L[1])
im.convert('RGB').quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(A + '/room_totems.png')

# ================================================================ the ruins, in this temple's stone
def dry(im, k=1.0):
    a = np.asarray(im).astype('float32').copy(); r, g, b = a[..., 0], a[..., 1], a[..., 2]; l = lum(a); leaf = (g > r * 1.22) & (g > b * 1.18)
    a[..., :3] = np.where(leaf[..., None], a[..., :3] * np.array((.86, .9, .8)), ramp(l * .92 * k, PALE)); return Image.fromarray(a.clip(0, 255).astype('uint8'))
spr = {'tm_hall': dry(pc('sh_temple'), .84), 'tm_keep0': dry(pc('sh_stat0')), 'tm_keep1': dry(pc('sh_stat1')), 'tm_keep2': dry(pc('sh_stat2')), 'tm_lamp': dry(pc('sh_lamp'), 1.25)}
u = np.asarray(spr['tm_keep2']).copy(); cy = u.shape[0] - 84                                    # the one they never finished: knees and a plinth, and a rough top
for x in range(u.shape[1]): h = cy + (x // 4 * 7) % 11; u[:h, x, 3] = 0; u[h:h + 3, x, :3] = np.minimum(255, u[h:h + 3, x, :3] * 1.15)
spr['tm_rough'] = Image.fromarray(u[cy:])
for i in range(5): spr['tm_pil%d' % i] = dry(pc('sh_pil%d' % i))
hall = np.asarray(spr['tm_hall']).copy(); print('hall', hall.shape)
wd = max(i.width for i in spr.values()) + 4; tot = [i for i in spr if i != 'tm_hall']; sh = Image.new('RGBA', (900, spr['tm_hall'].height + 210)); sh.paste(spr['tm_hall'], (0, 0)); x = 0; rect = {'tm_hall': [0, 0, *spr['tm_hall'].size]}; y = spr['tm_hall'].height + 2
for k in tot: sh.paste(spr[k], (x, y)); rect[k] = [x, y, *spr[k].size]; x += spr[k].width + 2
sh.save(A + '/temple.png')
for k in [k for k, v in at.items() if v['f'] == 'temple.png']: del at[k]
for k, r in rect.items(): at[k] = {'f': 'temple.png', 'r': r}
json.dump(at, open(A + '/atlas.json', 'w'), separators=(',', ':')); print(rect)
