#!/usr/bin/env python3
"""Bakes the Hartwood (v2.9): art/hart_ground.png (_a autumn, _w winter), 2560x1920, and art/hart.png, the ruined temple's
pieces (ht_*, with w: winter ones), whose rects go in art/atlas.json.   python3 -I tools/bake_hart.py project/art
AREAS WAYS MERE STREAM ROADS TERR STEPS here = HT_* in world_hart.gd: keep them in step. Turf and water are Craftland's own
tiles recoloured, as on the Mountain Pass; the temple's stone is drawn here at half size and doubled."""
import sys, json, math, random
import numpy as np
from PIL import Image
OUT = sys.argv[1]; lev = Image.open(OUT + '/cl_lev.png').convert('RGBA'); W, H = 2560, 1920
AREAS = [(1280, 1330, 340, 130), (1280, 1040, 460, 190), (1280, 640, 380, 262), (520, 870, 420, 270), (2050, 800, 380, 250), (1800, 1640, 340, 160), (640, 1650, 220, 130), (2290, 1310, 200, 120), (2350, 420, 170, 105)]
WAYS = [(640, 1660, 640, 1930), (640, 1640, 860, 1430), (860, 1430, 1180, 1330), (1500, 1330, 1900, 1350), (1900, 1350, 2570, 1300), (1500, 1290, 1800, 960), (2180, 1000, 2290, 1240), (860, 900, 1000, 960), (560, 1080, 600, 1580), (1700, 1350, 1800, 1540), (2210, 640, 2340, 470)]
ROADS = [[(640, 1930), (640, 1650), (840, 1430), (1160, 1335), (1500, 1335), (1900, 1355), (2250, 1310), (2570, 1300)], [(1280, 1330), (1280, 940)], [(1500, 1320), (1660, 1130), (1820, 960)], [(1210, 1000), (1000, 985), (840, 930), (752, 950)], [(1690, 1350), (1790, 1560)]]
MERE = (460, 840, 270, 132); STREAM = [(480, 900), (700, 1060), (880, 1220), (930, 1400), (960, 1600), (1050, 1930)]
TERR = (960, 430, 1600, 832); FACE = 28; SHADE = [((cx - 960) // 2, (cy - 430) // 2, l) for cx, cy, l in ((1000, 566, 52), (1000, 650, 46), (1000, 734, 34), (1560, 566, 34), (1560, 650, 16), (1560, 734, 52), (1000, 816, 52), (1096, 816, 34), (1464, 816, 52), (1560, 816, 16), (1490, 650, 12), (1076, 700, 12))]; STEPS = (1192, 1368, 904)
yy, xx = np.mgrid[0:H, 0:W].astype('float32')
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2; g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC); return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0
grain = lambda s: np.repeat(np.repeat(np.random.RandomState(s).rand(H // 2, W // 2), 2, 0), 2, 1).astype('float32')
def ramp(l, st): xs = [s[0] for s in st]; return np.stack([np.interp(l, xs, [s[1][k] for s in st]) for k in range(3)], -1)
lum = lambda a: a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11; cut = lambda x, y: lev.crop((x, y, x + 32, y + 32))
def fill(tiles, seed):
    r = random.Random(seed); im = Image.new('RGB', (W, H))
    for y in range(0, H, 32):
        for x in range(0, W, 32): im.paste(r.choice(tiles), (x, y))
    return lum(np.asarray(im).astype('float32'))
def seg_d(ax, ay, bx, by): vx, vy = bx - ax, by - ay; t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / (vx * vx + vy * vy), 0, 1); return np.hypot(xx - ax - vx * t, yy - ay - vy * t)
line_d = lambda p: np.minimum.reduce([seg_d(*a, *b) for a, b in zip(p, p[1:])])
def up(m, n): o = np.zeros_like(m); o[:-n] = m[n:]; return o
def dn(m, n): o = np.zeros_like(m); o[n:] = m[:-n]; return o
def paint(g, m, c, k=1.0): g[m] = g[m] * (1 - k) + np.array(c, 'float32') * k
hx = lambda s: np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s.split()], 'float32')
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16.0; TN = np.random.RandomState(3).rand(200000)
def tone(p, t): h, w = t.shape; b = np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w]; return p[np.clip(np.floor(t + .22 + b * .56), 0, 6).astype(int)]
STONE = hx('161c1a 2a342e 465246 687462 8e9a80 b6bf9e dfe3c4'); MOSS = hx('0e1c14 183020 26482a 3a6434 548242 78a456 a6c878'); SNOW = hx('7488a8 92a6c4 b0c2da cad8ea e0eaf6 f2f7fd ffffff')
def plates(w, h, cx, cy, seed, jit=.6, asp=1.3, warp=3.0):
    r = np.random.RandomState(seed); y, x = np.mgrid[0:h, 0:w]; gw, gh = w // cx + 6, h // cy + 6; jx, jy = (r.rand(gh, gw) - .5) * jit * cx, (r.rand(gh, gw) - .5) * jit * cy; X, Y = x + (noise(w, h, 8, seed + 1) - .5) * warp, y + (noise(w, h, 8, seed + 2) - .5) * warp
    ix, iy = x // cx + 3, y // cy + 3; d1 = np.full((h, w), 1e9); d2 = d1.copy(); who = np.zeros((h, w), int); ox = np.zeros((h, w)); oy = np.zeros((h, w))
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            v, u = np.clip(iy + dy, 0, gh - 1), np.clip(ix + dx, 0, gw - 1); ex = X - ((u - 2.5) * cx + jx[v, u]); ey = (Y - ((v - 2.5) * cy + jy[v, u])) * asp; d = np.hypot(ex, ey); n = d < d1
            d2 = np.where(n, d1, np.minimum(d2, d)); who = np.where(n, v * gw + u, who); ox = np.where(n, ex, ox); oy = np.where(n, ey, oy); d1 = np.where(n, d, d1)
    return d2 - d1, who, ox, oy
def flags(w, h, cx, cy, seed, base=3.0):
    gap, who, ox, oy = plates(w, h, cx, cy, seed); f = noise(w, h, 2, seed + 5) * .5 + noise(w, h, 4, seed + 6) * .5; t = base + (TN[who] - .5) * 1.4 + (f - .5) * .9; e = gap < 3; t = np.where(e & (ox + oy * 1.2 < 0), t + 1.1, np.where(e, t - .9, t)); t = np.where(gap < 1.1, .5, t)
    ch = (noise(w, h, 4, seed + 7) > .8) & (TN[who + 7] > .45); return np.where(ch & (gap > 1.1), t - .8, t)
big = lambda a: np.repeat(np.repeat(a, 2, 0), 2, 1)

d = np.full((H, W), 1e9, 'float32')
for x, y, rx, ry in AREAS: d = np.minimum(d, (np.hypot((xx - x) / rx, (yy - y) / ry) - 1) * min(rx, ry))
for w in WAYS: d = np.minimum(d, seg_d(*w) - 44)
rd = np.minimum.reduce([line_d(p) for p in ROADS]); wob = noise(W, H, 48, 11) * 16 - 8 + noise(W, H, 14, 12) * 6
mere = np.hypot((xx - MERE[0]) / MERE[2], (yy - MERE[1]) / MERE[3]) < 1 + np.minimum(wob / 110, .045); stream = line_d(STREAM) < 24 + wob * .5
n1 = noise(W, H, 96, 5) * .6 + noise(W, H, 28, 6) * .28 + grain(7) * .12; n2 = noise(W, H, 60, 25) * .6 + noise(W, H, 18, 26) * .3 + grain(27) * .1
terr = (xx >= TERR[0]) & (xx < TERR[2]) & (yy >= TERR[1]) & (yy < TERR[3])
gl = fill([cut(x, y) for x in (64, 96) for y in (64, 96)] * 6 + [cut(1216 + 32 * i, 896 + 32 * j) for i in range(10) for j in range(8)], 2)
dl = fill([cut(1824 + 32 * i, 928 + 32 * j) for i in range(2) for j in range(5)], 3); wl = fill([cut(128 * i + 32 * a, 1888 + 32 * b) for i in range(4) for a in (1, 2) for b in (0, 1)], 4)
G = {'': ([(30, (40, 70, 44)), (80, (72, 116, 60)), (120, (100, 146, 70)), (170, (150, 186, 98))], [(30, (18, 36, 30)), (80, (34, 62, 44)), (120, (50, 82, 52)), (170, (80, 112, 66))]),
     '_a': ([(30, (78, 58, 34)), (80, (138, 104, 48)), (120, (172, 134, 60)), (170, (210, 176, 98))], [(30, (42, 28, 24)), (80, (80, 52, 34)), (120, (108, 70, 40)), (170, (146, 98, 54))]),
     '_w': ([(30, (128, 148, 182)), (80, (196, 210, 230)), (120, (226, 236, 247)), (170, (252, 254, 255))], [(30, (64, 82, 112)), (80, (118, 138, 168)), (120, (152, 172, 200)), (170, (196, 212, 232))])}
for sea in ('', '_a', '_w'):
    lo, dk = G[sea]; k = np.clip((d + 6 + (n1 - .5) * 60) / 46.0, 0, 1); q = big(noise(W // 2, H // 2, 2, 33)); k = np.where(k > q * .7 + .15, 1.0, 0.0)[..., None]; g = ramp(gl, lo) * (1 - k) + ramp(gl, dk) * k
    # moss, litter and flowers, in drifts
    m = (n2 > .60) & (d < 30); g[m] = g[m] * .55 + ramp(gl, {'': [(30, (30, 74, 52)), (120, (74, 138, 82)), (170, (120, 176, 104))], '_a': [(30, (96, 44, 26)), (120, (178, 88, 40)), (170, (222, 136, 62))], '_w': [(30, (170, 188, 214)), (170, (255, 255, 255))]}[sea])[m] * .45
    r = np.random.RandomState(9)
    for i in range(5200):
        x, y = int(r.randint(4, W - 12)) // 2 * 2, int(r.randint(8, H - 12)) // 2 * 2
        if rd[y, x] < 34 or terr[y, x] or mere[y, x] or stream[y, x]: continue
        if sea == '_a': g[y:y + 2, x:x + 4] = [(214, 120, 44), (178, 70, 36), (232, 176, 72)][i % 3]; g[y + 2:y + 4, x + 2:x + 4] = (96, 48, 28)
        elif sea == '' and n2[y, x] > .56 and d[y, x] < 0: c = [(236, 240, 250), (168, 150, 230), (250, 226, 130)][int(n1[y, x] * 30) % 3]; g[y:y + 2, x:x + 2] = c; g[y + 2:y + 6, x:x + 2] = (52, 96, 52)
        elif sea == '' and i % 3 == 0: g[y:y + 6, x:x + 2] = g[y:y + 6, x:x + 2] * .72; g[y + 2:y + 6, x + 4:x + 6] = g[y + 2:y + 6, x + 4:x + 6] * .72
        elif sea == '_w' and i % 4 == 0: g[y:y + 2, x:x + 6] = (150, 168, 198)
    # the drovers' road: two ruts and a grown-over crown
    pw = 30 + noise(W, H, 40, 8) * 14 - 7 + grain(9) * 5; pm = (rd < pw) & ~terr; rut = np.abs(rd - 15 - (n1 - .5) * 6) < 5; DR = {'': [(40, (92, 72, 54)), (110, (158, 128, 92)), (170, (202, 172, 128))], '_a': [(40, (84, 60, 44)), (110, (146, 108, 74)), (170, (190, 152, 108))], '_w': [(40, (132, 134, 148)), (110, (188, 194, 210)), (170, (226, 232, 243))]}[sea]
    c = ramp(dl, DR); g[pm] = c[pm]; paint(g, pm & rut, DR[0][1], .30); crown = pm & (rd < 7) & (n2 > .50); g[crown] = ramp(gl, lo)[crown] * .85; paint(g, pm & ~dn(pm, 3), (40, 34, 34), .45); paint(g, ~pm & dn(pm, 3), (30, 36, 34), .25)
    # the avenue up to the steps: flags half gone under the turf
    a0 = (1192, 904, 1368, 1300); aw, ah = (a0[2] - a0[0]) // 2, (a0[3] - a0[1]) // 2; t = flags(aw, ah, 14, 10, 71, 2.9); y, x = np.mgrid[0:ah, 0:aw]; keep = big((noise(aw, ah, 6, 72) + (1 - y / ah) * .5 - np.abs(x - aw / 2) / aw * .5) > .42); s = big(tone(STONE, t - (.0 if sea != '_w' else -.6))); v = g[a0[1]:a0[3], a0[0]:a0[2]]; v[keep] = s[keep]; paint(v, ~keep & dn(keep, 2), (30, 40, 34), .4)
    # water
    wm = (mere | stream) & ~terr; frozen = sea == '_w'; c = ramp(wl, [(50, (28, 66, 84)), (85, (54, 116, 126)), (120, (170, 214, 210))] if not frozen else [(50, (120, 160, 194)), (85, (168, 202, 226)), (120, (232, 244, 252))]); g[wm] = c[wm]
    deep = np.hypot((xx - MERE[0]) / MERE[2], (yy - MERE[1]) / MERE[3]) < .72 + wob / 160; paint(g, deep, (18, 48, 72) if not frozen else (110, 150, 190), .35); paint(g, wm & ~dn(wm, 10), (24, 44, 48), .6); paint(g, wm & ~dn(wm, 4), (22, 26, 26), .9)
    for k_ in (up(wm, 3), np.roll(wm, 3, 1), np.roll(wm, -3, 1)): paint(g, wm & ~k_, (190, 222, 214), .55)
    # the road's bridge
    WD = hx('2a1c14 48301e 6a4a2e 8e683e b48a56 d2ae78 f0f4fa'); bx0, bx1, by0, by1 = 862, 994, 1378, 1434
    g[by1:by1 + 10, bx0 + 6:bx1 - 6] *= .5
    for x in range(bx0, bx1, 12):
        j = int(TN[x] * 4) // 2 * 2; g[by0 + j:by1 + j, x:x + 10] = WD[3]; g[by0 + j:by0 + j + 2, x:x + 10] = WD[5]; g[by0 + j:by1 + j, x:x + 2] = WD[4]; g[by0 + j:by1 + j, x + 8:x + 10] = WD[1]; g[by0 + j:by1 + j, x + 10:x + 12] = WD[0]
        if frozen: g[by0 + j:by0 + j + 26, x:x + 8] = (232, 240, 250)
    # the terrace, its face and its steps
    tw, th = (TERR[2] - TERR[0]) // 2, (TERR[3] - TERR[1]) // 2; t = flags(tw, th, 22, 15, 61, 2.5); y, x = np.mgrid[0:th, 0:tw]; cx, cy = tw / 2, th * .60; R = np.hypot(x - cx, (y - cy) * 1.45); f = noise(tw, th, 2, 66)
    for a, b, n, tt in ((76, 98, 24, 3.0), (100, 104, 1, 4.4), (44, 72, 16, 2.4), (40, 42, 1, 4.6), (0, 40, 1, 2.0)):
        an = np.arctan2((y - cy) * 1.45, x - cx); u = an / math.tau * n % 1; kk = np.floor(an / math.tau * n).astype(int) % 97; v = tt + (TN[kk + a * 9] - .5) * 1.1 + (f - .5) + np.where(b - R < 2, -.9, 0) + np.where(R - a < 1.6, .8, 0); v = np.where((n > 1) & (u * R * math.tau / n < 1.2), .4, v); mm = (R >= a) & (R < b); t = np.where(mm, v, t)
    # antlers set in the middle of the ring, in pale stone
    ant = np.zeros((th, tw), bool)
    for s in (-1, 1):
        P = [(s * 3, 16), (s * 9, 4), (s * 18, -4), (s * 24, -14), (s * 22, -25)]; T = [((s * 9, 4), (s * 7, -9)), ((s * 18, -4), (s * 14, -18)), ((s * 24, -14), (s * 32, -20))]
        for (ax, ay), (bx, by) in list(zip(P, P[1:])) + T:
            q = np.clip(((x - cx - ax) * (bx - ax) + (y - cy - ay * .8) * (by - ay) * .8) / ((bx - ax) ** 2 + ((by - ay) * .8) ** 2), 0, 1); ant |= np.hypot(x - cx - ax - (bx - ax) * q, y - cy - ay * .8 - (by - ay) * .8 * q) < 2.1
    t = np.where(ant, 5.4 + (f - .5), np.where(np.roll(ant, (1, 1), (0, 1)), .8, t)); im = tone(STONE, t); ed = np.minimum(np.minimum(x, tw - 1 - x), th - 1 - y)
    ms = (noise(tw, th, 12, 67) * .7 + noise(tw, th, 3, 68) * .3 + np.clip(1 - ed / 40.0, 0, 1) * .22) > .66; ms &= ~ant; P_ = SNOW if frozen else MOSS if sea == '' else hx('24180e 40280f 6a4416 96661f c08a30 dcae52 f2d488'); im[ms] = tone(P_, 2.6 + (f - .5) * 2.4 + (t - 3) * .3)[ms]; im[~ms & dn(ms, 1)] *= .7
    for X_, Y_, L in SHADE:                          # what stands on it throws a shadow, down and to the right
        q = np.clip(((x - X_) * .8 + (y - Y_) * .45) / (L * .92), 0, 1); m = np.hypot(x - X_ - L * .8 * q, y - Y_ - L * .45 * q) < 9 - 2 * q; im[m] *= .62
    im[:42] *= (.55 + np.clip((np.arange(42) - 30) / 12.0, 0, 1) * .45)[:, None, None]
    g[TERR[1]:TERR[3], TERR[0]:TERR[2]] = big(im); w = tw; y, x = np.mgrid[0:FACE // 2, 0:w]; t = 2.2 + (TN[(x // 17) * 3 + 11] - .5) + (noise(w, 16, 2, 69)[:FACE // 2] - .5); t = np.where(y == 0, 5.2, np.where(y == 1, 4.0, t)); t = np.where((x % 17 == 0) & (y > 0), .5, t); t = t - (y / 14.0) * 1.2; g[TERR[3]:TERR[3] + FACE, TERR[0]:TERR[2]] = big(tone(STONE, t))
    for i in range(8): paint(g[TERR[3] + FACE + i * 2:TERR[3] + FACE + i * 2 + 2, TERR[0]:TERR[2]], slice(None), (18, 26, 28), .45 * (1 - i / 8))
    for x0, x1 in ((TERR[0] - 6, TERR[0]), (TERR[2], TERR[2] + 6)): g[TERR[1]:TERR[3] + FACE, x0:x1] = STONE[1 if x0 > 1000 else 2]
    sx0, sx1, sy1 = STEPS; n = 6; sh = (sy1 - TERR[3]) // n
    for i in range(n):
        y0 = TERR[3] + i * sh; ww = (sx1 - sx0) // 2; t = 3.6 - i * .25 + (noise(ww, 8, 2, 80 + i)[:sh // 2] - .5) * 1.2; t[0] = 5.4; t[-1] = 1.2; g[y0:y0 + sh, sx0:sx1] = big(tone(STONE, t))
    for x0 in (sx0 - 14, sx1): t = np.full(((sy1 - TERR[3]) // 2 + 4, 7), 3.6); t[:, 0] = 4.8; t[:, -1] = 1.4; t[0] = 5.6; t[-1] = 1; g[TERR[3] - 8:TERR[3] - 8 + t.shape[0] * 2, x0:x0 + 14] = big(tone(STONE, t))
    im = Image.fromarray(g.clip(0, 255).astype('uint8')); im.quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/hart_ground%s.png' % sea)

# ================================================================ sprites, at half size
spr = {}
def course(w, h, bw, bh, seed, base=3.0):
    y, x = np.mgrid[0:h, 0:w]; ry = (h - 1 - y) // bh; q = (ry % 2) * bw // 2; bx, by = (x + q) % bw, bh - 1 - (h - 1 - y) % bh; b = (ry * 37 + (x + q) // bw * 7 + seed * 11) % 9999; f = noise(w, h, 2, seed) * .5 + noise(w, h, 4, seed + 1) * .5
    t = base + (TN[b] - .5) * 1.3 + (f - .5) * 1.0; t = np.where((by == 1) | (bx == 1), t + 1.0, t); t = np.where((by == bh - 2) | (bx == bw - 1), t - .8, t); t = np.where((by == 0) | (bx == 0), .5, t); return np.where((TN[b + 5] > .72) & (np.hypot(bx - bw * .8, by - bh + 2) < 3.4), 1.0, t)
def put(name, t, a, winter=True, pal=None, moss=None):
    for w in (0, 1) if winter else (0,):
        im = tone(STONE, t) if pal is None else pal.copy()
        if moss is not None: im[moss] = tone(SNOW if w else MOSS, 2.8 + (noise(t.shape[1], t.shape[0], 2, 91) - .5) * 2.6)[moss]
        if w: top = a & ~dn(a, 3); im[top] = SNOW[5]; e = dn(top, 1) & a & ~top; im[e] = SNOW[3]
        ol = a & ~(up(a, 1) & dn(a, 1) & np.roll(a, 1, 1) & np.roll(a, -1, 1)); im[ol & ~(w * dn(~a, 1)).astype(bool)] *= .45
        o = np.dstack([im, a * 255.0]).clip(0, 255).astype('uint8'); spr[('w:' if w else '') + name] = Image.fromarray(o).resize((o.shape[1] * 2, o.shape[0] * 2), 0)
# the back wall: three walls and an open side, they built it. What stands of the longest
w, h = 320, 104; y, x = np.mgrid[0:h, 0:w]; t = course(w, h, 20, 10, 5, 2.9); prof = np.interp(np.arange(w), [0, 18, 40, 70, 104, 120, 200, 216, 236, 262, 290, 319], [66, 52, 40, 34, 8, 4, 4, 10, 30, 26, 58, 74]) + (noise(w, 8, 6, 6)[0] - .5) * 12; prof = np.floor(prof / 10) * 10 + 4; a = y >= prof[None, :]
for x0 in (12, 52, 92, 220, 260, 300):              # half columns down the face
    m = np.abs(x - x0) < 7; t = np.where(m, 3.9 - np.abs(x - x0 + 2.5) * .36 + (noise(w, h, 2, 9) - .5) * .8 - ((h - y) % 21 == 0) * 1.8, t); t = np.where((np.abs(x - x0) >= 7) & (x - x0 >= 7) & (x - x0 < 10), t - 1.1, t)
arch = (np.abs(x - 160) < 19) & (y > 52) | (np.hypot((x - 160) / 19.0, (y - 54) / 20.0) < 1); rim = ((np.abs(x - 160) < 25) & (y > 52) | (np.hypot((x - 160) / 25.0, (y - 54) / 26.0) < 1)) & ~arch; an = np.arctan2(y - 54, x - 160)
t = np.where(rim, 4.4 - ((np.floor(an * 6) != np.floor(np.roll(an, 1, 1) * 6)) & (y < 54)) * 3 - ((y >= 54) & (y % 10 == 0)) * 3 + (noise(w, h, 2, 8) - .5), t)
rel = np.zeros((h, w), bool)                        # the hart's head over the door, antlers to the eaves
for s in (-1, 1):
    P = [(s * 3, 22), (s * 10, 17), (s * 22, 15), (s * 32, 9), (s * 34, 1)]; T = [((s * 10, 17), (s * 9, 7)), ((s * 22, 15), (s * 20, 4)), ((s * 32, 9), (s * 42, 6)), ((s * 22, 15), (s * 30, 19))]
    for (ax, ay), (bx, by) in list(zip(P, P[1:])) + T: q = np.clip(((x - 160 - ax) * (bx - ax) + (y - 4 - ay) * (by - ay)) / float((bx - ax) ** 2 + (by - ay) ** 2), 0, 1); rel |= np.hypot(x - 160 - ax - (bx - ax) * q, y - 4 - ay - (by - ay) * q) < 1.9
rel |= np.hypot((x - 160) / 5.0, (y - 29) / 8.0) < 1; t = np.where(np.roll(rel, (1, 1), (0, 1)) & ~rel, .6, t); t = np.where(rel, 5.6, t)
door = arch & (y < h); steps = door & (y > 86); inner = np.where(steps, 1.6 + (y % 6 == 0) * 1.4 - (y - 86) * -.02, .2 + (noise(w, h, 3, 12) - .5) * .5)
ms = ((noise(w, h, 9, 13) * .6 + noise(w, h, 3, 14) * .4 + np.clip(1 - (y - prof[None, :]) / 26.0, 0, 1) * .20 + np.clip((y - 84) / 20.0, 0, 1) * .16) > .66) & ~rel & ~arch
put('ht_wall', np.where(door, inner, t), a, moss=ms)
iv = (arch | rim) & (y > 40); f = noise(w, h, 3, 21) * .6 + noise(w, h, 2, 22) * .4; hang = np.zeros((h, w), bool); r = np.random.RandomState(23)
for i in range(70): cx = r.randint(130, 191); y0, ln = r.randint(24, 40), r.randint(34, 72); q = np.abs(x - cx - np.sin(y / 5.0 + i) * 1.6) < 2.6; hang |= q & (y >= y0) & (y < min(h - 1, y0 + ln))
iv |= hang; lf = 2.4 + (f - .5) * 4.4 + ((x + y * 2) % 5 == 0) * .9 - ((x * 2 + y) % 7 == 0) * 1.0; o = tone(MOSS, lf)
for k, nm in ((0, 'ht_ivy'), (1, 'ht_ivyo')):
    m = iv & (y > 26) if not k else iv & (y > 26) & ((np.abs(x - 160) > 14) | (y < 48 + 6 * np.sin(x)));
    for w_ in (0, 1):
        im = o.copy() if not w_ else tone(hx('1a2a2c 2c4444 4a6460 7a9490 b0c4c6 dce8f0 ffffff'), lf); e = m & ~np.roll(m, -1, 0); im[e] *= .5; q = np.dstack([im, m * 255.0]).clip(0, 255).astype('uint8')[:, 118:204]; spr[('w:' if w_ else '') + nm] = Image.fromarray(q).resize((q.shape[1] * 2, q.shape[0] * 2), 0)
# columns, whole and otherwise
def col(name, hgt, cap, seed, tilt=0):
    w, h = 26, hgt + (12 if cap else 0) + 6; y, x = np.mgrid[0:h, 0:w]; top = 12 if cap else 0; jag = np.zeros(w) if cap else np.floor((noise(w, 8, 3, seed)[0] - .5) * 12) + 5; sx = x - 12.5; shaft = (np.abs(sx) < 8) & (y >= top + jag[None, :]) & (y < h - 7); base = (np.abs(sx) < 11) & (y >= h - 7) & (y < h - 3) | (np.abs(sx) < 12.6) & (y >= h - 3); a = shaft | base
    t = 5.5 - np.abs(sx + 3) * .46 + (noise(w, h, 2, seed + 1) - .5) * .9 - (np.floor(sx) % 4 == 0) * .8; t = np.where((h - y) % 24 == 0, .8, np.where((h - y) % 24 == 23, t + .8, t)); t = np.where(base, 5.2 - np.abs(sx + 4) * .25 - (y == h - 4) * 1.6 + (y == h - 7) * 1.0, t)
    if cap: c = (np.abs(sx) < 8 + np.clip(11 - y, 0, 8) * .55) & (y < 12); a |= c; t = np.where(c, 5.6 - np.abs(sx + 3) * .2 - (y == 4) * 2.4 - (y == 11) * 2 + (y == 0) * .8, t)
    else: rm = shaft & ~dn(shaft, 2); t = np.where(rm, 5.2, t)
    ms = (noise(w, h, 4, seed + 3) + np.clip((y - h + 26) / 26.0, 0, 1) * .3 + np.clip((sx) / 8.0, -1, 1) * .12) > .80; put(name, t, a, moss=ms & a)
col('ht_col0', 84, True, 31); col('ht_col1', 58, False, 41); col('ht_col2', 26, False, 51); col('ht_col3', 74, False, 58)
w, h = 44, 20; y, x = np.mgrid[0:h, 0:w]; a = (np.abs(y - 10) < 8) & (x > 5) & (x < 38) | (np.hypot((x - 6) / 5.5, (y - 10) / 8.0) < 1) | (np.hypot((x - 38) / 5.5, (y - 10) / 8.0) < 1); t = 5.6 - np.abs(y - 6) * .36 + (noise(w, h, 2, 61) - .5) - (y % 4 == 0) * .7 - (x == 22) * 2; e = np.hypot((x - 38) / 5.5, (y - 10) / 8.0) < 1; t = np.where(e, 3.6 - (np.abs(np.hypot((x - 38) / 5.5, (y - 10) / 8.0) - .55) < .12) * 1.5, t); put('ht_drum', t, a, moss=a & (noise(w, h, 4, 62) + (y - 10) * -.02 > .72))
# the statue: a hart at the edge of the avenue, on a plinth
b = Image.open(OUT + '/an/wl_buck.png').crop((0, (4 + 2) * 32, 32, (4 + 3) * 32)); q = np.asarray(b).astype('float32'); w, h = 44, 62; t = np.full((h, w), 3.0); a = np.zeros((h, w), bool); y, x = np.mgrid[0:h, 0:w]; pl = (x > 4) & (x < 39) & (y >= 34) & (y < 58) | (x > 1) & (x < 42) & ((y >= 32) & (y < 36) | (y >= 57)); t = np.where(pl, 3.4 + (noise(w, h, 2, 71) - .5) * 1.0 - (x > 34) * 1.2 + (x < 7) * .8 + (y == 32) * 1.8 - (y == 36) * 1.8 - (y == 47) * 1.6 * ((x > 4) & (x < 39)) + (y == 57) * 1.2, t); a |= pl
hm = q[..., 3] > 0; tt = np.interp(lum(q), [0, 40, 90, 140, 220], [1.4, 2.0, 3.8, 4.8, 5.8]); s = (slice(1, 33), slice(6, 38)); t[s] = np.where(hm, tt, t[s]); a[s] |= hm; put('ht_hart', t, a, moss=pl & (noise(w, h, 4, 72) + (y - 30) * .006 > .76))
# the offering stone, worn to a dish
w, h = 46, 26; y, x = np.mgrid[0:h, 0:w]; tp = np.hypot((x - 22.5) / 21.0, (y - 9) / 8.0); a = (tp < 1) | (np.abs(x - 22.5) < 20 - np.clip(y - 18, 0, 8) * .6) & (y >= 9) & (y < 25); ds = np.hypot((x - 22.5) / 13.0, (y - 9) / 4.6); t = np.where(tp < 1, 4.6 + (noise(w, h, 2, 81) - .5), 2.6 - (y - 12) * .08 - np.abs(x - 14) * .05 + (noise(w, h, 2, 82) - .5)); t = np.where(ds < 1, 2.2 + (y - 9) * .3, t); put('ht_stone', t, a, moss=a & (tp >= 1) & (noise(w, h, 4, 83) > .60))
# a feeding table for the farm: a dished top on a post, with what's left of breakfast on it
w, h = 34, 34; y, x = np.mgrid[0:h, 0:w]; WD = hx('2a1c14 48301e 6a4a2e 8e683e b48a56 d2ae78 f0d8a8'); im = np.zeros((h, w, 3), 'float32'); a = np.zeros((h, w), bool)
ps = (np.abs(x - 16.5) < 3) & (y > 14) & (y < 33) | (np.abs(np.abs(x - 16.5) - (y - 15) * .8 - 1) < 1.4) & (y > 14) & (y < 23) | (np.abs(x - 16.5) < 7) & (y > 30) & (y < 34); im[ps] = tone(WD, 3.4 - (x - 14) * .35 + (noise(w, h, 2, 95) - .5))[ps]; a |= ps
tp = np.hypot((x - 16.5) / 16.4, (y - 9.5) / 6.6) < 1; ed = tp | dn(tp, 3); im[ed] = tone(WD, np.where(tp, 4.6 + np.sin(x * 1.1) * .5, 2.0) + (noise(w, h, 2, 96) - .5))[ed]; a |= ed; ds = np.hypot((x - 16.5) / 13.4, (y - 9.5) / 4.6) < 1; im[ds] = tone(WD, 2.0 + (y - 7) * .3)[ds]
r = np.random.RandomState(9)
for i in range(44):
    q, u = 16.5 + (r.rand() - .5) * 20, 9.5 + (r.rand() - .5) * 6
    if np.hypot((q - 16.5) / 12, (u - 9.5) / 4) < 1: im[int(u), int(q)] = [(232, 204, 120), (214, 150, 70), (148, 176, 84), (206, 92, 70)][i % 4]
for wn in (0, 1):
    g_ = im.copy(); ol = a & ~(up(a, 1) & dn(a, 1) & np.roll(a, 1, 1) & np.roll(a, -1, 1)); g_[ol] *= .45
    if wn: rm = tp & ~ds; g_[rm] = SNOW[5]
    o = np.dstack([g_, a * 255.0]).clip(0, 255).astype('uint8'); spr[('w:' if wn else '') + 'ht_table'] = Image.fromarray(o).resize((w * 2, h * 2), 0)
sheet = Image.new('RGBA', (1024, 900)); X = Y = sh = 0; rects = {}
for k, im in sorted(spr.items(), key=lambda t: -t[1].height):
    bb = im.getbbox(); im = im.crop((0, bb[1], im.width, bb[3]))
    if X + im.width + 2 > 1024: X, Y, sh = 0, Y + sh + 2, 0
    sheet.paste(im, (X, Y)); rects[k] = [X, Y, im.width, im.height]; X += im.width + 2; sh = max(sh, im.height)
sheet.crop((0, 0, 1024, Y + sh)).save(OUT + '/hart.png'); p = OUT + '/atlas.json'; at = json.load(open(p))
for k in [k for k, v in at.items() if v['f'] == 'hart.png']: del at[k]
for k, r in rects.items(): assert k not in at, k; at[k] = {'f': 'hart.png', 'r': r}
json.dump(at, open(p, 'w'), separators=(',', ':')); print(rects)
