#!/usr/bin/env python3
"""Bakes Thornwood's ground (v2.10): art/thorn_ground.png (_a autumn, _w winter), 1536x1664, pool and footpaths included, in the
Hartwood's manner (bake_hart.py) so the two woods meet.   python3 -I tools/bake_thorn.py project/art
AREAS WAYS PATHS POOL OAK GROVE here = TH_* in world_wood.gd: keep them in step."""
import sys, math, random
import numpy as np
from PIL import Image
OUT = sys.argv[1]; lev = Image.open(OUT + '/cl_lev.png').convert('RGBA'); W, H = 1536, 1664
AREAS = [(760, 800, 330, 210), (1340, 900, 150, 100), (400, 1050, 290, 180), (1240, 600, 170, 105), (1130, 1420, 220, 125), (470, 1420, 170, 95), (290, 720, 160, 95), (760, 220, 250, 118)]
WAYS = [(1200, 900, 1500, 910), (1000, 850, 1240, 900), (760, 640, 760, 300), (400, 730, 520, 780), (40, 706, 200, 712), (290, 780, 330, 920), (600, 960, 560, 1010), (400, 1180, 450, 1380), (560, 1440, 760, 1480), (760, 1480, 980, 1440), (760, 1480, 760, 1640), (1230, 1360, 1330, 960), (1260, 640, 1310, 860), (1330, 560, 1500, 520), (870, 200, 890, 20)]
PATHS = [[(1536, 910), (1240, 900), (1000, 860), (850, 850), (690, 850), (520, 780), (400, 730), (290, 716), (0, 706)], [(690, 850), (610, 960), (580, 1080), (540, 1160), (410, 1190), (450, 1390), (560, 1440), (760, 1480), (980, 1440), (1230, 1360), (1330, 960), (1330, 900)],
         [(760, 1480), (760, 1664)], [(1320, 900), (1300, 760), (1250, 640), (1330, 550), (1536, 520)], [(850, 850), (900, 700), (860, 590), (770, 540), (760, 220)], [(760, 230), (850, 200), (885, 120), (890, 0)]]
POOL = (380, 1040, 150, 78); OAK = (760, 760); GROVE = (760, 196, 118, 58)
yy, xx = np.mgrid[0:H, 0:W].astype('float32')
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2; g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC); return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0
grain = lambda s: np.repeat(np.repeat(np.random.RandomState(s).rand(H // 2, W // 2), 2, 0), 2, 1).astype('float32')
def ramp(l, st): xs = [s[0] for s in st]; return np.stack([np.interp(l, xs, [s[1][k] for s in st]) for k in range(3)], -1)
lum = lambda a: a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11; cut = lambda x, y: lev.crop((x, y, x + 32, y + 32)); big = lambda a: np.repeat(np.repeat(a, 2, 0), 2, 1)
def fill(tiles, seed):
    r = random.Random(seed); im = Image.new('RGB', (W, H))
    for y in range(0, H, 32):
        for x in range(0, W, 32): im.paste(r.choice(tiles), (x, y))
    return lum(np.asarray(im).astype('float32'))
def seg_d(ax, ay, bx, by): vx, vy = bx - ax, by - ay; t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / (vx * vx + vy * vy), 0, 1); return np.hypot(xx - ax - vx * t, yy - ay - vy * t)
def up(m, n): o = np.zeros_like(m); o[:-n] = m[n:]; return o
def dn(m, n): o = np.zeros_like(m); o[n:] = m[:-n]; return o
def paint(g, m, c, k=1.0): g[m] = g[m] * (1 - k) + np.array(c, 'float32') * k
d = np.full((H, W), 1e9, 'float32')
for x, y, rx, ry in AREAS: d = np.minimum(d, (np.hypot((xx - x) / rx, (yy - y) / ry) - 1) * min(rx, ry))
for w in WAYS: d = np.minimum(d, seg_d(*w) - 42)
wx, wy = xx.copy(), yy.copy(); xx = wx + np.sin(wy * .017) * 9; yy = wy + np.sin(wx * .015) * 9       # the paths wander, as they always have
rd = np.minimum.reduce([seg_d(*a, *b) for p in PATHS for a, b in zip(p, p[1:])]); xx, yy = wx, wy
wob = noise(W, H, 48, 11) * 16 - 8 + noise(W, H, 14, 12) * 6; ph = np.hypot((xx - POOL[0]) / POOL[2], (yy - POOL[1]) / POOL[3]); pool = ph < 1 + np.minimum(wob / 110, .045); deep = ph < .68 + wob / 150
n1 = noise(W, H, 96, 5) * .6 + noise(W, H, 28, 6) * .28 + grain(7) * .12; n2 = noise(W, H, 60, 25) * .6 + noise(W, H, 18, 26) * .3 + grain(27) * .1
gl = fill([cut(x, y) for x in (64, 96) for y in (64, 96)] * 6 + [cut(1216 + 32 * i, 896 + 32 * j) for i in range(10) for j in range(8)], 2)
dl = fill([cut(1824 + 32 * i, 928 + 32 * j) for i in range(2) for j in range(5)], 3); wl = fill([cut(128 * i + 32 * a, 1888 + 32 * b) for i in range(4) for a in (1, 2) for b in (0, 1)], 4)
oak = np.hypot((xx - OAK[0]) / 190, (yy - OAK[1] - 20) / 92)
# old flags round the altar in the grove, the first of the Hartwood's stone
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16.0; TN = np.random.RandomState(3).rand(99999); hx = lambda s: np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s.split()], 'float32'); STONE = hx('161c1a 2a342e 465246 687462 8e9a80 b6bf9e dfe3c4')
gw, gh = 150, 84; y, x = np.mgrid[0:gh, 0:gw]; r = np.random.RandomState(5); jx, jy = (r.rand(20, 20) - .5) * 9, (r.rand(20, 20) - .5) * 6; d1 = np.full((gh, gw), 1e9); d2 = d1.copy(); who = np.zeros((gh, gw), int); ox = np.zeros((gh, gw)); oy = np.zeros((gh, gw))
for v in range(12):
    for u in range(12): ex, ey = x - u * 14 - jx[v, u], (y - v * 10 - jy[v, u]) * 1.3; q = np.hypot(ex, ey); n = q < d1; d2 = np.where(n, d1, np.minimum(d2, q)); who = np.where(n, v * 12 + u, who); ox = np.where(n, ex, ox); oy = np.where(n, ey, oy); d1 = np.where(n, q, d1)
gap = d2 - d1; t = 2.9 + (TN[who] - .5) * 1.5 + (noise(gw, gh, 2, 8) - .5) * .9; e = gap < 3; t = np.where(e & (ox + oy < 0), t + 1.1, np.where(e, t - .9, t)); t = np.where(gap < 1.1, .5, t); fl = STONE[np.clip(np.floor(t + .22 + np.tile(B4, (21, 38))[:gh, :gw] * .56), 0, 6).astype(int)]
keep = np.hypot((x - gw / 2) / (gw / 2.0), (y - gh / 2) / (gh / 2.0)) + (noise(gw, gh, 6, 9) - .5) * .7 < .88
G = {'': ([(30, (40, 70, 44)), (80, (72, 116, 60)), (120, (100, 146, 70)), (170, (150, 186, 98))], [(30, (18, 36, 30)), (80, (34, 62, 44)), (120, (50, 82, 52)), (170, (80, 112, 66))]),
     '_a': ([(30, (78, 58, 34)), (80, (138, 104, 48)), (120, (172, 134, 60)), (170, (210, 176, 98))], [(30, (42, 28, 24)), (80, (80, 52, 34)), (120, (108, 70, 40)), (170, (146, 98, 54))]),
     '_w': ([(30, (128, 148, 182)), (80, (196, 210, 230)), (120, (226, 236, 247)), (170, (252, 254, 255))], [(30, (64, 82, 112)), (80, (118, 138, 168)), (120, (152, 172, 200)), (170, (196, 212, 232))])}
for sea in ('', '_a', '_w'):
    lo, dk = G[sea]; q = big(noise(W // 2, H // 2, 2, 33)); k = np.clip((d + 6 + (n1 - .5) * 60) / 46.0, 0, 1); k = np.maximum(k, np.clip(1.25 - oak, 0, 1) * .75); k = (k > q * .7 + .15)[..., None] * 1.0; g = ramp(gl, lo) * (1 - k) + ramp(gl, dk) * k
    m = (n2 > .58) & (d < 30); g[m] = g[m] * .55 + ramp(gl, {'': [(30, (30, 74, 52)), (120, (74, 138, 82)), (170, (120, 176, 104))], '_a': [(30, (96, 44, 26)), (120, (178, 88, 40)), (170, (222, 136, 62))], '_w': [(30, (170, 188, 214)), (170, (255, 255, 255))]}[sea])[m] * .45
    r = np.random.RandomState(9)
    for i in range(3200):
        x, y = int(r.randint(4, W - 12)) // 2 * 2, int(r.randint(8, H - 12)) // 2 * 2
        if rd[y, x] < 30 or pool[y, x]: continue
        if sea == '_a': g[y:y + 2, x:x + 4] = [(214, 120, 44), (178, 70, 36), (232, 176, 72)][i % 3]; g[y + 2:y + 4, x + 2:x + 4] = (96, 48, 28)
        elif sea == '' and n2[y, x] > .56 and d[y, x] < 0: c = [(250, 226, 130), (236, 240, 250), (232, 150, 170)][int(n1[y, x] * 30) % 3]; g[y:y + 2, x:x + 2] = c; g[y + 2:y + 6, x:x + 2] = (52, 96, 52)
        elif sea == '' and i % 3 == 0: g[y:y + 6, x:x + 2] = g[y:y + 6, x:x + 2] * .72; g[y + 2:y + 6, x + 4:x + 6] = g[y + 2:y + 6, x + 4:x + 6] * .72
        elif sea == '_w' and i % 4 == 0: g[y:y + 2, x:x + 6] = (150, 168, 198)
    # footpaths: one pair of boots wide, worn in the middle
    pw = 21 + noise(W, H, 40, 8) * 13 - 6 + grain(9) * 5; pm = rd < pw; DR = {'': [(40, (92, 72, 54)), (110, (152, 122, 88)), (170, (198, 168, 124))], '_a': [(40, (84, 60, 44)), (110, (146, 108, 74)), (170, (190, 152, 108))], '_w': [(40, (132, 134, 148)), (110, (188, 194, 210)), (170, (226, 232, 243))]}[sea]
    c = ramp(dl, DR); g[pm] = c[pm]; paint(g, pm & (rd < 8 + (n1 - .5) * 10), DR[2][1], .22); paint(g, pm & (n2 > .63), ramp(np.array([80.]), lo)[0], .55); paint(g, pm & ~dn(pm, 3), (40, 34, 34), .45); paint(g, ~pm & dn(pm, 3), (30, 36, 34), .25)
    # roots, running out from under the oak
    r = np.random.RandomState(12); RT = [(62, 44, 32), (104, 78, 54), (140, 110, 76)] if sea != '_w' else [(70, 58, 56), (120, 104, 98), (214, 222, 234)]
    for i in range(13):
        a = i / 13.0 * math.tau + r.rand() * .3; X, Y, L = OAK[0] + math.cos(a) * 58, OAK[1] + 14 + math.sin(a) * 26, r.randint(26, 58)
        for s in range(L): a += (r.rand() - .5) * .30; X += math.cos(a) * 2; Y += math.sin(a) * 1.3; w_ = 6 if s < L * .4 else 4 if s < L * .75 else 2; u, v = int(X) // 2 * 2, int(Y) // 2 * 2; g[v:v + 2, u:u + w_] = RT[2]; g[v + 2:v + w_, u:u + w_] = RT[1]; g[v + w_:v + w_ + 2, u:u + w_] = RT[0]
    # the grove's flags
    v = g[GROVE[1] - gh:GROVE[1] + gh, GROVE[0] - gw:GROVE[0] + gw]; K = big(keep); s = big(fl); s = s * .55 + np.array((226, 234, 246)) * .45 if sea == '_w' else s; v[K] = s[K]; paint(v, ~K & dn(K, 2), (30, 40, 34), .4)
    fz = sea == '_w'; c = ramp(wl, [(50, (28, 66, 84)), (85, (54, 116, 126)), (120, (170, 214, 210))] if not fz else [(50, (120, 160, 194)), (85, (168, 202, 226)), (120, (232, 244, 252))]); g[pool] = c[pool]; paint(g, deep, (18, 48, 72) if not fz else (110, 150, 190), .35); paint(g, pool & ~dn(pool, 10), (24, 44, 48), .6); paint(g, pool & ~dn(pool, 4), (22, 26, 26), .9)
    for k_ in (up(pool, 3), np.roll(pool, 3, 1), np.roll(pool, -3, 1)): paint(g, pool & ~k_, (190, 222, 214), .55)
    Image.fromarray(g.clip(0, 255).astype('uint8')).quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/thorn_ground%s.png' % sea)
