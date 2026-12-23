#!/usr/bin/env python3
"""Whole-screen pictures for the places that are one screen big (v1.6): the Glade, the orchard, the pasture and the fen
(with an autumn and a snowy version of the first three), and the insides of the Great Dome, the Hall of Noon and the boathouse. Also
art/shed.png, Tolly's boat. Nothing here is collision: the solid shapes are in the code, and have to match.
  python3 -I tools/bake_rooms.py <project/art>"""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
OUT = sys.argv[1]; W, H = 1280, 720
at = json.load(open(OUT + '/atlas.json')); sheets = {}
SEA = ''                                  # '', '_a' or '_w': which season's trees to use (tools/bake_seasons.py goes first)
def pc(k, sc=1.0, flip=False):
    a = at.get('%s:%s' % (SEA[1:], k), at[k]) if SEA else at[k]; f = a['f']
    if f not in sheets: sheets[f] = Image.open(OUT + '/' + f).convert('RGBA')
    x, y, w, h = a['r']; i = sheets[f].crop((x, y, x + w, y + h))
    if sc != 1.0: i = i.resize((max(1, round(w * sc)), max(1, round(h * sc))), 0)
    return i.transpose(Image.FLIP_LEFT_RIGHT) if flip else i
def noise(cell, seed, w=W, h=H):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2
    return np.asarray(Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC).crop((0, 0, w, h)), 'float32') / 255
yy, xx = np.mgrid[0:H, 0:W].astype('float32'); BY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47
dith = np.repeat(np.repeat(BY[(np.arange(H // 2)[:, None] % 4), (np.arange(W // 2)[None] % 4)], 2, 0), 2, 1)
def lum(a): return a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
def ramp(l, st): return np.stack([np.interp(l, [s[0] for s in st], [s[1][k] for s in st]) for k in range(3)], -1)
def step(v, n=9): return np.floor(np.clip(v, 0, 1) * n + dith * 0.9) / n
def dn(m, n):
    o = np.zeros_like(m); o[n:] = m[:-n]; return o
def up(m, n):
    o = np.zeros_like(m); o[:-n] = m[n:]; return o
def paint(g, m, c, k=1.0): g[m] = g[m] * (1 - k) + np.array(c, 'float32') * k
def ell(c, r): return ((xx - c[0]) / r[0]) ** 2 + ((yy - c[1]) / r[1]) ** 2
def seg(pts):
    d = np.full((H, W), 1e9, 'float32')
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        vx, vy = bx - ax, by - ay; t = np.clip(((xx - ax) * vx + (yy - ay) * vy) / (vx * vx + vy * vy + 1e-6), 0, 1); d = np.minimum(d, np.hypot(xx - ax - vx * t, yy - ay - vy * t))
    return d
def turf(seed):
    r = random.Random(seed); im = Image.new('RGBA', (W, H)); ts = [pc('gr%d' % i) for i in range(5)]
    for y in range(0, H, 32):
        for x in range(0, W, 32): im.paste(r.choice(ts), (x, y))
    return np.asarray(im)[..., :3].astype('float32').copy()
def tint(g, m, lo, hi, v): k = step(v)[..., None]; g[:] = np.where(m[..., None], g * (np.array(lo) * (1 - k) + np.array(hi) * k), g)
def put(im, k, x, y, sc=1.0, mod=(1, 1, 1), flip=False, sh=True):
    i = pc(k, sc, flip) if isinstance(k, str) else k
    if sh:
        s = Image.new('RGBA', im.size); ImageDraw.Draw(s).ellipse([x - i.width * .32, y - i.width * .11, x + i.width * .40, y + i.width * .10], fill=(8, 18, 14, 82)); im.alpha_composite(s)
    if mod != (1, 1, 1): a = np.asarray(i).astype('float32').copy(); a[..., :3] = (a[..., :3] * np.array(mod)).clip(0, 255); i = Image.fromarray(a.astype('uint8'))
    X, Y = round(x - i.width / 2), round(y - i.height); l, t = max(0, -X), max(0, -Y)
    if l < i.width and t < i.height: im.alpha_composite(i.crop((l, t, i.width, i.height)), (X + l, Y + t))
def snowy(i, k=1.0):
    if SEA == '_w': return i
    a = np.asarray(i).astype('float32').copy(); l = lum(a); al = a[..., 3] > 0
    grn = (a[..., 1] > a[..., 0] * 0.96) & (a[..., 1] > a[..., 2])
    top = al & grn & (l > 74); a[..., :3] = np.where(top[..., None], ramp(l, [(60, (128, 150, 186)), (110, (206, 220, 238)), (170, (250, 252, 255))]), a[..., :3]); un = al & grn & ~top; a[un, :3] = a[un, :3] * [0.86, 0.92, 1.2]
    return Image.fromarray(a.clip(0, 255).astype('uint8'))
def save(im, n, cols=255): (im if isinstance(im, Image.Image) else Image.fromarray(im.clip(0, 255).astype('uint8'))).convert('RGB').quantize(cols, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/room_%s.png' % n)

# ---- the shared part: a clearing with woodland all the way to the edges of the screen
def clearing(seed, lo, hi, path, winter=False, rx=430.0, ry=226.0, cy=436.0, floor=(0.30, 0.42, 0.34)):
    n1, n2, n3 = noise(120, seed), noise(38, seed + 1), noise(14, seed + 2)
    d = (np.abs((xx - 640) / rx) ** 3.2 + np.abs((yy - cy) / ry) ** 3.2) ** (1 / 3.2) + (n2 - .5) * 0.10 + (n3 - .5) * 0.03
    d = np.minimum(d, seg(path) / 62.0 + 0.30 + (n3 - .5) * 0.2) if path else d
    g = turf(seed); inside = d < 1.0
    tint(g, np.ones((H, W), bool), lo, hi, n1 * .62 + n2 * .38)
    if SEA == '_a':
        g = g * np.array((1.14, .90, .62)); r = random.Random(seed + 9)          # turned grass, and what's come down on it
        for _ in range(520): x, y = r.randrange(0, W - 8) // 2 * 2, r.randrange(190, H - 8) // 2 * 2; g[y:y + 2, x:x + 4] = r.choice([(200, 112, 46), (184, 80, 42), (216, 154, 58), (150, 66, 31)])
    if winter: l = lum(g); g = ramp(l, [(30, (150, 170, 200)), (80, (206, 218, 234)), (130, (238, 244, 252)), (190, (255, 255, 255))]); g = g * (0.90 + 0.10 * step(n1 * .6 + n2 * .4)[..., None])
    k = np.clip((d - 0.97) / 0.34, 0, 1); k = step(k, 6)[..., None]; g = g * (1 - k) + g * np.array(floor) * k
    if path:
        pd = seg(path) + (n3 - .5) * 14 + (n2 - .5) * 10; p = pd < 23; earth = ramp(step(n2 * .5 + n3 * .5) * 100, [(0, (150, 108, 66)), (60, (190, 142, 88)), (100, (214, 168, 108))])
        if winter: earth = earth * 0.55 + np.array((206, 214, 226)) * 0.45
        g[p] = earth[p] * (1 - 0.55 * k[p]); paint(g, ~p & dn(p, 3), (70, 74, 40) if not winter else (130, 146, 172), 0.5); paint(g, p & ~dn(p, 3), (110, 76, 48), 0.45)
    return g, d
def woods(im, seed, kinds, gap=(470, 830), winter=False, back=236, dark=0.42, side=214):
    r = random.Random(seed); spots = []
    y = 40.0
    while y < 1010:
        x = -30.0 + r.random() * 40
        while x < W + 60:
            px, py = x + r.uniform(-14, 14), y + r.uniform(-10, 10)
            top = py < back + 8 * math.sin(px * .02); bot = py > 786
            if (top or bot or px < side - 20 * math.sin(py * .013) or px > W - side + 20 * math.sin(py * .017)) and not (bot and gap[0] < px < gap[1]): spots.append((py, px))
            x += r.uniform(44, 66)
        y += 32
    for py, px in sorted(spots):
        e = min(abs(px - 640) / 640.0, 1.2); dp = max(0.0, (back - py) / max(1, back)) if 300 < px < 980 else max(0.0, (e - 0.70) / 0.30); k = 1.0 - dark * min(1.0, dp)
        kd = r.choice(kinds); i = pc(kd[0], kd[1] * r.uniform(.92, 1.12), r.random() < .5); i = snowy(i) if winter else i
        put(im, i, px, py, mod=(k * .96, k, k * .98))
def scatter(im, seed, n, kinds, d, lo=0.80, hi=1.02, box=(240, 250, 1040, 716), keep=(), winter=False):
    r = random.Random(seed); out = []
    for _ in range(n * 6):
        x, y = r.uniform(box[0], box[2]), r.uniform(box[1], box[3])
        if not lo < d[int(y), int(x)] < hi or any(math.hypot(x - a, y - b) < c for a, b, c in keep): continue
        out.append((y, x)); 
        if len(out) >= n: break
    for y, x in sorted(out): kd = r.choice(kinds); i = pc(kd[0], kd[1] * r.uniform(.8, 1.2), r.random() < .5); put(im, snowy(i) if winter else i, x, y, sh=False)
def flowers(im, seed, n, cols, d, box=(270, 250, 1010, 640), lim=0.94):
    r = random.Random(seed); q = ImageDraw.Draw(im)
    for _ in range(n):
        x, y = r.uniform(box[0], box[2]) // 2 * 2, r.uniform(box[1], box[3]) // 2 * 2
        if d[int(y), int(x)] > lim: continue
        c = r.choice(cols)
        for _ in range(r.randrange(2, 6)): ax, ay = x + r.randrange(-9, 10) * 2, y + r.randrange(-5, 6) * 2; q.rectangle([ax, ay + 4, ax + 1, ay + 7], fill=(52, 92, 40)); q.rectangle([ax - 2, ay, ax + 3, ay + 3], fill=c); q.rectangle([ax, ay, ax + 1, ay + 1], fill=(255, 246, 190))
def img(g): return Image.fromarray(np.dstack([g.clip(0, 255), np.full((H, W), 255.0)]).astype('uint8'))
def water(g, e, deep, light, bank=(92, 72, 48), rim=(168, 200, 170)):
    m = e < 1.0; b = (e < 1.16) & ~m; paint(g, b, bank, 0.8); n = noise(26, 77) * .6 + noise(9, 78) * .4; v = step(np.clip((1.0 - e) * 1.5, 0, 1) * .75 + n * .25, 8)[..., None]
    g[m] = (np.array(light, 'float32') * (1 - v) + np.array(deep, 'float32') * v)[m]; paint(g, m & ~dn(m, 7), (np.array(deep) * .55), 0.75); paint(g, m & ~up(m, 3), rim, 0.7)
    r = random.Random(5)
    for _ in range(900):
        x, y = r.randrange(0, W - 20) // 2 * 2, r.randrange(0, H - 4) // 2 * 2
        if e[y, x] < 0.88 and e[y, min(W - 1, x + 16)] < 0.88 and r.random() < .35: g[y:y + 2, x:x + r.randrange(3, 8) * 2] = g[y:y + 2, x:x + 14].mean((0, 1)) * .72 + np.array(rim, 'float32') * .28

# ---- Greenwood Glade
for SEA in ('', '_a', '_w'):
    w = SEA == '_w'; fall = SEA == '_a'
    g, d = clearing(11, (0.60, 0.78, 0.52), (0.96, 1.06, 0.80), [(640, 736), (636, 640), (620, 560), (660, 470)], w); im = img(g)
    if not w and not fall: flowers(im, 3, 90, [(232, 160, 200), (240, 234, 210), (230, 204, 92), (184, 154, 224)], d)
    scatter(im, 4, 70, [('cl_tuftg', .8), ('a11_fern', .9), ('a11_fern2', .9), ('cl_tuft', .8)], d, 0.84, 1.10, winter=w); woods(im, 5, [('cl_oak1', 1.15), ('cl_oak2', 1.2), ('cl_oak4', 1.05), ('cl_pineT', 1.0), ('cl_oak3', 1.1)], winter=w)
    if not w:                       # mushrooms in a ring, and a fallen trunk with moss on it
        q = ImageDraw.Draw(im)
        for i in range(9): a = i / 9 * math.tau; x, y = int(960 + 34 * math.cos(a)) // 2 * 2, int(396 + 17 * math.sin(a)) // 2 * 2; q.rectangle([x, y, x + 3, y + 5], fill=(240, 230, 206)); q.rectangle([x - 4, y - 4, x + 7, y], fill=(196, 62, 52)); q.rectangle([x - 2, y - 6, x + 5, y - 4], fill=(222, 88, 70)); q.rectangle([x, y - 4, x + 1, y - 3], fill=(255, 240, 226))
    put(im, 'cl_log2', 330, 420, 1.6); save(im, 'glade' + SEA)
# ---- the Old Orchard: three crooked rows, a wall, and the hill going on behind it
for SEA in ('', '_a', '_w'):
    w = SEA == '_w'; fall = SEA == '_a'
    g, d = clearing(21, (0.56, 0.72, 0.42), (0.98, 1.04, 0.74), [(640, 736), (640, 600), (560, 520), (700, 410), (600, 320)], w, 470, 240, 440); im = img(g); r = random.Random(8)
    for i in range(24): i2 = pc('cl_pineT' if i % 4 == 0 else r.choice(['cl_apple', 'cl_pear', 'cl_cherry']), .9); put(im, snowy(i2) if w else i2, -20 + i * 57 + r.uniform(-10, 10), 176 + r.uniform(-14, 12), mod=(.66, .74, .68))
    q = ImageDraw.Draw(im)                # the wall: courses of field stone, down in one place
    for x in range(0, W, 2):
        if 760 < x < 842 : continue
    for row in range(4):
        x = -10 - row * 9
        while x < W:
            bw = r.randrange(9, 17) * 2; y = 204 + row * 9 + int(3 * math.sin((x + 20) * .012)); hole = 742 < x + bw / 2 < 850 and row < 3 - int(abs(x + bw / 2 - 796) / 27)
            if not hole: c = r.randrange(-12, 12); q.rectangle([x, y, x + bw, y + 10], fill=(52, 48, 46)); q.rectangle([x + 2, y + 2, x + bw - 1, y + 9], fill=(128 + c, 122 + c, 108 + c)); q.rectangle([x + 2, y + 2, x + bw - 1, y + 3], fill=(176 + c, 170 + c, 152 + c) if not w or row else (246, 250, 255))
            x += bw + 1
    for _ in range(16): x, y = 796 + r.uniform(-60, 50), 252 + r.uniform(-4, 14); q.rectangle([x, y, x + r.randrange(8, 16), y + 9], fill=(52, 48, 46)); q.rectangle([x + 1, y + 1, x + 9, y + 6], fill=(140, 134, 118))
    for x in range(0, W, 2): q.rectangle([x, 241 + int(3 * math.sin((x + 20) * .012)), x + 1, 247], fill=(40, 54, 30) if not w else (150, 164, 188))
    scatter(im, 24, 80, [('cl_tuftg', .8), ('cl_tuftb', .6), ('cl_tuft', .7)], d, 0.2, 1.10, winter=w)
    for row in range(3):
        for t in range(5):
            x, y = 340 + t * 155 + row * 26, 300 + row * 112
            if not w:
                for _ in range(7): a, b = x + r.uniform(-44, 44), y + r.uniform(4, 26); c = [(194, 58, 46), (200, 162, 50), (142, 42, 58)][(t + row) % 3]; q = ImageDraw.Draw(im); q.rectangle([a // 2 * 2, b // 2 * 2, a // 2 * 2 + 5, b // 2 * 2 + 5], fill=(40, 40, 24)); q.rectangle([a // 2 * 2, b // 2 * 2, a // 2 * 2 + 4, b // 2 * 2 + 3], fill=c)
            i = pc(['cl_apple', 'cl_pear', 'cl_cherry'][(t + row) % 3], 1.25, (t * 3 + row) % 2 == 0); put(im, snowy(i) if w else i, x, y + 12)
    woods(im, 25, [('cl_apple', 1.1), ('cl_pear', 1.05), ('cl_oak1', 1.1), ('cl_cherry', 1.1)], winter=w, back=0, side=196)
    put(im, 'cl_log1', 980, 590, 1.0); save(im, 'orchard' + SEA)
# ---- Thistledown Pasture: open ground, the fell behind it, the millpond
POND = ell((800, 320), (150, 72))
for SEA in ('', '_a', '_w'):
    w = SEA == '_w'; fall = SEA == '_a'
    g, d = clearing(31, (0.62, 0.78, 0.44), (1.02, 1.08, 0.74), None, w, 900, 500, 500); n1, n2, n3 = noise(90, 33), noise(30, 34), noise(12, 35)
    pd = np.minimum(seg([(640, 736), (640, 600), (600, 520), (450, 462)]), seg([(600, 520), (760, 430), (690, 318)])) + (n3 - .5) * 14 + (n2 - .5) * 10; p = pd < 19; paint(g, p, (196, 152, 96) if not w else (206, 212, 222), 0.72); paint(g, ~p & dn(p, 3), (74, 84, 40), 0.35)
    e = ell((430, 392), (104, 56)); rg = e < 1.0 + (n2 - .5) * .2; paint(g, rg, (188, 146, 92), 0.78); paint(g, rg & ~dn(rg, 4), (120, 86, 54), 0.5)
    hill = 176 + 26 * np.sin(xx * .006 + 1) + 14 * np.sin(xx * .017)      # the fell, two ridges of it, and sky over that
    sky = yy < hill - 70; far = (yy < hill - 6) & ~sky; near = (yy < 206 + 5 * np.sin(xx * .02)) & ~sky & ~far
    g[sky] = ramp(step(yy / 130.0) * 100, [(0, (112, 164, 206)), (100, (206, 226, 224))])[sky]
    v = step(n1 * .5 + n2 * .3 + .2 * n3); fc = (ramp(v * 100, [(0, (92, 126, 104)), (100, (138, 164, 120))]), ramp(v * 100, [(0, (92, 132, 62)), (100, (146, 182, 86))])); 
    if w: fc = (ramp(v * 100, [(0, (168, 188, 214)), (100, (222, 232, 246))]), ramp(v * 100, [(0, (196, 210, 230)), (100, (244, 248, 255))]))
    g[far] = fc[0][far]; g[near] = fc[1][near]; paint(g, far & ~dn(far | near, 3), (196, 214, 170) if not w else (255, 255, 255), .7); paint(g, near & ~dn(near, 3), (190, 210, 120) if not w else (255, 255, 255), .7)
    pw = POND + (n2 - .5) * .18 + (n3 - .5) * .06
    if w: water(g, pw, (176, 204, 224), (222, 236, 246), (170, 184, 204), (255, 255, 255))
    else: water(g, pw, (24, 66, 86), (62, 134, 138))
    im = img(g); r = random.Random(36)
    for i in range(30): x = -10 + i * 45 + r.uniform(-9, 9); i2 = pc(r.choice(['cl_tuft', 'cl_tuft', 'cl_tuftg']), 1.5, i % 2 == 0); put(im, snowy(i2) if w else i2, x, 214 + r.uniform(-4, 4), mod=(.74, .9, .62) if not w else (1, 1, 1), sh=False)
    for i in range(7): x = [30, 84, 150, 1130, 1186, 1250, 1060][i]; i2 = pc(['cl_oak1', 'cl_oak4', 'cl_oak2'][i % 3], 1.0, i % 2 == 0); put(im, snowy(i2) if w else i2, x, [236, 250, 232, 240, 256, 238, 226][i])
    if not w and not fall: flowers(im, 37, 90, [(240, 224, 112), (232, 160, 200), (248, 248, 240)], np.where((pw < 1.3) | rg | p, 9, 0), (10, 236, 1270, 700), 1)
    scatter(im, 38, 90, [('cl_tuftg', .7), ('cl_tuftb', .6), ('cl_tuft', .6)], np.where((pw < 1.25) | rg | p, 9, .5), 0, 1, (10, 240, 1270, 716), winter=w)
    q = ImageDraw.Draw(im)                 # a rail fence down each side, where the walking stops
    for sx in (240, 1040):
        for y in range(250, 720, 44):
            c = (106, 74, 46); q.rectangle([sx - 4, y - 26, sx + 4, y + 6], fill=(44, 30, 24)); q.rectangle([sx - 2, y - 24, sx + 2, y + 4], fill=(150, 108, 68)); q.rectangle([sx - 2, y - 24, sx + 2, y - 22], fill=(206, 164, 112) if not w else (255, 255, 255))
            for o in (-16, -6): q.rectangle([sx - 1, y + o + 14, sx + 1, y + o + 44 - 14], fill=c)
    for i in range(9): a = [2.7, 2.9, 3.3, .1, .3, 5.9, .55, 3.6, 2.5][i]; i2 = pc('a13_reedL' if i % 2 else 'a13_reedS', .7); put(im, i2, 800 + 158 * math.cos(a), 326 + 78 * math.sin(a), sh=False)
    save(im, 'pasture' + SEA)
SEA = ''
# ---- the Hollow Fen: black water all round, and a raft of peat to stand on
n1, n2, n3 = noise(110, 41), noise(34, 42), noise(12, 43); g = turf(41)
v = step(n1 * .55 + n2 * .45); g = g * ((np.array((.44, .54, .42)) * (1 - v[..., None])) + np.array((.76, .80, .54)) * v[..., None])
land = (np.abs((xx - 640) / 404) ** 3 + np.abs((yy - 436) / 206) ** 3) ** (1 / 3.0); land = np.minimum(land, seg([(640, 740), (640, 600)]) / 74.0); land = np.minimum(land, seg([(500, 300), (500, 238)]) / 90.0); wob = (n2 - .5) * .30 + (n3 - .5) * .08
e = 1.0 / np.maximum(0.05, land + wob) ** 1.6; e = np.where(land + wob > 1, 1 - np.clip((land + wob - 1) * 1.6, 0, .98), 1.0 + (1 - land - wob) * 3)
for c, rr in (((690, 385), (86, 38)), ((452, 428), (52, 26)), ((880, 392), (48, 22))): e = np.minimum(e, ell(c, rr) + (n2 - .5) * .5 + (n3 - .5) * .14)
pd = np.minimum(seg([(640, 740), (640, 600), (590, 480), (530, 360), (500, 262)]), seg([(590, 480), (760, 490), (900, 500)])) + (n3 - .5) * 16 + (n2 - .5) * 12; p = (pd < 17) & (e > 1.1); paint(g, p, (104, 88, 58), .62); paint(g, ~p & dn(p, 3), (46, 44, 28), .5)
water(g, e, (16, 34, 40), (46, 80, 78), (62, 54, 36), (132, 168, 146)); im = img(g); r = random.Random(44); sp = []
for i in range(56):
    x, y = r.uniform(-10, W + 10), r.uniform(120, 214) if i < 30 else r.uniform(214, 716)
    if i >= 30 and 200 < x < 1080: x = r.choice([r.uniform(0, 170), r.uniform(1110, 1280)])
    if abs(x - 500) < 96 and y > 150: continue
    sp.append((y, x))
for y, x in sorted(sp): k = .40 + .34 * min(1, max(0, (y - 100) / 160)); put(im, pc(r.choice(['cl_pineT', 'a11_pine', 'cl_pineM', 'cl_pineU']), r.uniform(.8, 1.05), r.random() < .5), x, y, mod=(k * .9, k, k * .96))
scatter(im, 45, 60, [('cl_tuft', .7), ('cl_tuftg', .7)], np.where(p, 9, np.where(e > 1.2, .5, 9)), 0, 1, (240, 246, 1040, 700)); scatter(im, 46, 90, [('g_n_reed', .95), ('a13_reedS', .7), ('g_n_reed', .8)], e, .82, 1.22, (60, 240, 1220, 716), keep=[(640, 640, 70), (500, 250, 80)])
q = ImageDraw.Draw(im)
for i in range(34):
    x, y = r.randrange(40, 1240) // 2 * 2, r.randrange(230, 690) // 2 * 2
    if e[y, x] < .75: q.ellipse([x, y, x + 15, y + 7], fill=(38, 66, 40)); q.ellipse([x, y - 2, x + 15, y + 5], fill=(78, 116, 62)); q.rectangle([x + 8, y, x + 15, y + 1], fill=(26, 50, 50))
save(im, 'fen')

# ================================================================ insides
def inside(floor, wallc, wall_lo, dark, fr=(256, 268, 1024, 640), wt=150):
    im = Image.new('RGBA', (W, H), dark + (255,)); q = ImageDraw.Draw(im); x0, y0, x1, y1 = fr
    q.rectangle([x0 - 26, wt - 16, x1 + 26, y1 + 12], fill=wall_lo); q.rectangle([x0, wt, x1, y0], fill=wallc); im.paste(floor.crop((0, 0, x1 - x0, y1 - y0)), (x0, y0)); return im, ImageDraw.Draw(im)
def slabs(w, h, a, b, seed, s=32, edge=0.72):
    r = random.Random(seed); im = Image.new('RGBA', (w, h)); q = ImageDraw.Draw(im)
    for j, y in enumerate(range(0, h, s)):
        for x in range(-(j % 2) * s, w, s * 2):
            k = r.random(); c = tuple(int(a[i] * (1 - k) + b[i] * k) for i in range(3)); q.rectangle([x, y, x + s * 2 - 1, y + s - 1], fill=tuple(int(v * edge) for v in c)); q.rectangle([x, y, x + s * 2 - 3, y + s - 3], fill=c); q.rectangle([x, y, x + s * 2 - 3, y + 1], fill=tuple(min(255, int(v * 1.12)) for v in c))
            for _ in range(3): u, v_ = x + r.randrange(4, s * 2 - 8), y + r.randrange(4, s - 6); q.rectangle([u, v_, u + 3, v_ + 1], fill=tuple(int(v * .9) for v in c))
    return im
TE, TL, GO = (30, 84, 102), (92, 196, 186), (252, 214, 110)
# the Great Dome: pale stone, a tiled star in the floor, arches, and shelves of glass that catch the lamps
im, q = inside(slabs(768, 372, (206, 170, 128), (226, 192, 150), 1), (222, 190, 150), (92, 62, 54), (26, 16, 24)); r = random.Random(3)
for i in range(9): x = 256 + i * 96; q.rectangle([x - 7, 150, x + 7, 268], fill=(150, 108, 84)); q.rectangle([x - 5, 150, x + 4, 268], fill=(244, 220, 184)); q.rectangle([x - 5, 150, x - 3, 268], fill=(255, 244, 218)); q.rectangle([x - 10, 258, x + 10, 268], fill=(196, 152, 112)); q.rectangle([x - 10, 150, x + 10, 158], fill=GO)
for i in range(8):
    x = 256 + i * 96 + 48; q.pieslice([x - 32, 164, x + 32, 228], 180, 360, fill=(120, 80, 70)); q.rectangle([x - 32, 196, x + 32, 262], fill=(120, 80, 70)); q.pieslice([x - 28, 168, x + 28, 224], 180, 360, fill=TE); q.rectangle([x - 28, 196, x + 28, 262], fill=TE)
    for k in range(5): q.line([(x - 26 + k * 13, 200), (x, 170)], fill=(48, 136, 144))
    if i in (1, 2, 5):                                   # shelves
        for sy in (208, 234, 260):
            q.rectangle([x - 28, sy, x + 28, sy + 3], fill=(150, 104, 64))
            for k in range(5): bx = x - 24 + k * 11; c = r.choice([(255, 180, 70), TL, (240, 116, 90), (190, 150, 230), (150, 210, 120)]); h = r.randrange(8, 17); q.rectangle([bx, sy - h, bx + 6, sy - 1], fill=c); q.rectangle([bx + 2, sy - h - 3, bx + 4, sy - h], fill=c); q.rectangle([bx + 1, sy - h + 2, bx + 2, sy - 4], fill=(255, 255, 255))
q.rectangle([940, 176, 1024, 322], fill=(70, 40, 38)); q.rectangle([944, 180, 1020, 318], fill=(176, 104, 76))           # the furnace
for j in range(9):
    for x in range(944 - (j % 2) * 10, 1020, 20): q.rectangle([max(944, x), 180 + j * 15, min(1020, x + 18), 193 + j * 15], fill=(188 - j * 6, 114 - j * 4, 82 - j * 3))
q.pieslice([958, 262, 1012, 330], 180, 360, fill=(40, 18, 22)); q.rectangle([958, 294, 1012, 318], fill=(40, 18, 22)); q.pieslice([964, 270, 1006, 326], 180, 360, fill=(190, 70, 30)); q.rectangle([964, 296, 1006, 316], fill=(224, 104, 36))
s = Image.new('RGBA', (300, 300)); sq = ImageDraw.Draw(s); sq.ellipse([0, 0, 299, 299], fill=TE); sq.ellipse([10, 10, 289, 289], fill=(236, 204, 156)); sq.ellipse([18, 18, 281, 281], fill=(48, 136, 144))
for i in range(8): a = i / 8 * math.tau; sq.polygon([(150 + 128 * math.cos(a), 150 + 128 * math.sin(a)), (150 + 46 * math.cos(a + .39), 150 + 46 * math.sin(a + .39)), (150, 150), (150 + 46 * math.cos(a - .39), 150 + 46 * math.sin(a - .39))], fill=(250, 226, 176) if i % 2 else GO)
sq.ellipse([118, 118, 181, 181], fill=(214, 96, 64)); sq.ellipse([130, 130, 169, 169], fill=GO); s = s.resize((150, 84), 0).resize((300, 168), 0); im.alpha_composite(s, (490, 400))
for (x, y) in ((420, 500), (470, 540)): i = pc('wa_rug', 1.1); im.alpha_composite(i, (x - i.width // 2, y - i.height // 2))
save(im, 'dome')
# the Hall of Noon: red rock squared off, and the long picture round the wall
im, q = inside(slabs(768, 372, (168, 96, 68), (190, 114, 80), 5), (150, 80, 62), (60, 26, 30), (18, 8, 14)); q.rectangle([256, 160, 1024, 256], fill=(236, 204, 150)); q.rectangle([256, 160, 1024, 165], fill=(196, 132, 74)); q.rectangle([256, 250, 1024, 256], fill=(196, 132, 74)); r = random.Random(9)
for x in range(256, 1024, 2): h = 226 + int(6 * math.sin(x * .02)); q.rectangle([x, h, x + 1, 249], fill=(214, 156, 92) if x < 700 else (150, 164, 84)); q.rectangle([x, h, x + 1, h + 1], fill=(168, 104, 62))
for i in range(5): x = 280 + i * 34; q.rectangle([x, 206, x + 3, 230], fill=(110, 74, 48)); q.ellipse([x - 9, 194, x + 12, 212], fill=(96, 132, 74))
q.pieslice([430, 186, 494, 250], 180, 360, fill=TE); q.rectangle([436, 218, 488, 232], fill=(248, 228, 188)); q.pieslice([440, 192, 470, 226], 180, 270, fill=TL)
for i in range(26): x = 520 + i * 15; y = 222 + int(4 * math.sin(i * .9)); c = [(150, 52, 48), (40, 96, 108), (110, 74, 48), (190, 118, 50)][i % 4]; q.rectangle([x, y, x + 5, y + 12], fill=c); q.ellipse([x, y - 6, x + 5, y], fill=(86, 48, 38)); q.rectangle([x + 7, y + 1, x + 9, y + 5], fill=GO)
q.ellipse([516, 214, 526, 218], fill=(224, 170, 80)); q.rectangle([930, 210, 937, 238], fill=(150, 52, 48)); q.ellipse([929, 200, 938, 210], fill=(86, 48, 38)); q.line([(936, 214), (946, 198)], fill=(86, 48, 38), width=3); q.ellipse([941, 188, 953, 200], fill=GO)
for i in range(8): a = i / 8 * math.tau; q.line([(947 + 9 * math.cos(a), 194 + 9 * math.sin(a)), (947 + 15 * math.cos(a), 194 + 15 * math.sin(a))], fill=(224, 150, 50), width=2)
for k in range(3): q.polygon([(956 + k * 26, 240), (980 + k * 26, 196 + k * 8), (1004 + k * 20, 240)], fill=[(120, 146, 92), (92, 124, 84), (72, 102, 76)][k])
q.rectangle([1025, 150, 1050, 256], fill=(60, 26, 30))
s = Image.new('RGBA', (180, 100)); sq = ImageDraw.Draw(s)
for c, k in (((224, 150, 84), 0), ((240, 178, 100), 8), ((250, 208, 130), 18)): sq.ellipse([k, k * .55, 179 - k, 99 - k * .55], fill=c)
for i in range(12): a = i / 12 * math.tau; sq.polygon([(90 + 80 * math.cos(a), 50 + 44 * math.sin(a)), (90 + 30 * math.cos(a + .2), 50 + 17 * math.sin(a + .2)), (90 + 30 * math.cos(a - .2), 50 + 17 * math.sin(a - .2))], fill=(255, 238, 180))
sq.ellipse([64, 36, 116, 64], fill=(255, 246, 208)); im.alpha_composite(s.resize((360, 200), 0), (460, 380)); q = ImageDraw.Draw(im)
q.ellipse([622, 128, 658, 158], fill=(255, 240, 180)); save(im, 'noon')
# the old boathouse: boards, a workbench under the window, and the slip going down into the river
fl = Image.new('RGBA', (768, 372)); fq = ImageDraw.Draw(fl); r = random.Random(4)
for j in range(24):
    x = -r.randrange(0, 90)
    while x < 768: w_ = r.randrange(70, 150); c = r.randrange(-10, 12); fq.rectangle([x, j * 16, x + w_, j * 16 + 15], fill=(62, 42, 34)); fq.rectangle([x, j * 16, x + w_ - 2, j * 16 + 13], fill=(132 + c, 94 + c, 62 + c)); fq.rectangle([x, j * 16, x + w_ - 2, j * 16 + 1], fill=(164 + c, 122 + c, 82 + c)); fq.rectangle([x + 3, j * 16 + 6, x + 5, j * 16 + 8], fill=(66, 46, 38)); x += w_
im, q = inside(fl, (112, 78, 54), (48, 32, 28), (12, 12, 18))
for x in range(256, 1024, 24): c = r.randrange(-9, 9); q.rectangle([x, 150, x + 22, 268], fill=(118 + c, 82 + c, 56 + c)); q.rectangle([x, 150, x + 1, 268], fill=(150 + c, 108 + c, 74 + c)); q.rectangle([x + 23, 150, x + 24, 268], fill=(58, 38, 32))
q.rectangle([256, 176, 1024, 186], fill=(78, 52, 40)); q.rectangle([256, 176, 1024, 178], fill=(156, 114, 78)); q.rectangle([256, 262, 1024, 270], fill=(58, 38, 32))
q.rectangle([352, 192, 448, 250], fill=(58, 38, 32)); q.rectangle([358, 198, 442, 244], fill=(150, 198, 214)); q.rectangle([358, 226, 442, 244], fill=(84, 138, 96)); q.rectangle([398, 198, 402, 244], fill=(58, 38, 32)); q.rectangle([358, 218, 442, 221], fill=(58, 38, 32)); q.rectangle([362, 202, 376, 206], fill=(236, 250, 252))
for i, x in enumerate((520, 560, 600)): q.rectangle([x, 196, x + 3, 256], fill=(180, 138, 90)); q.ellipse([x - 6, 236, x + 9, 262], fill=(196, 154, 102)) if i < 2 else q.rectangle([x - 8, 240, x + 11, 258], fill=(96, 110, 126))
q.arc([660, 192, 716, 248], 0, 359, fill=(196, 170, 120), width=7); q.arc([666, 198, 710, 242], 0, 359, fill=(150, 124, 84), width=2)
q.rectangle([850, 164, 1024, 360], fill=(40, 28, 26)); q.rectangle([858, 172, 1024, 270], fill=(150, 200, 206)); q.rectangle([858, 226, 1024, 270], fill=(74, 124, 80))
for i in range(12): q.rectangle([858 + i * 14, 222 - (i * 7) % 11, 868 + i * 14, 232], fill=(58, 104, 66))
q.rectangle([858, 262, 1024, 470], fill=(34, 90, 110))                                   # the river, in under the doors
for _ in range(60): x, y = r.randrange(860, 1006) // 2 * 2, r.randrange(270, 466) // 2 * 2; q.rectangle([x, y, x + r.randrange(6, 18), y + 1], fill=r.choice([(66, 138, 150), (52, 116, 132), (150, 208, 206)]))
q.rectangle([850, 262, 857, 474], fill=(78, 52, 40)); q.rectangle([850, 466, 1024, 476], fill=(78, 52, 40)); q.rectangle([850, 466, 1024, 468], fill=(164, 122, 82))
for i in range(4): q.rectangle([790 + i * 16, 330 + i * 0, 800 + i * 16, 440], fill=(96, 66, 46)); q.rectangle([790 + i * 16, 330, 792 + i * 16, 440], fill=(150, 108, 74))
save(im, 'boathouse')

# ---- Tolly's boat, twice: under the sheet, and not
spr = {}; OL = (30, 22, 28, 255)
def boat(sheet, lamp):
    im = Image.new('RGBA', (92, 56)); q = ImageDraw.Draw(im)
    if sheet:
        for x in (20, 66): q.line([(x - 6, 52), (x + 4, 34)], fill=OL, width=4); q.line([(x + 10, 52), (x, 34)], fill=OL, width=4); q.line([(x - 6, 52), (x + 4, 34)], fill=(138, 96, 62, 255), width=2); q.line([(x + 10, 52), (x, 34)], fill=(138, 96, 62, 255), width=2)
    hull = [(4, 20), (12, 38), (24, 43), (66, 43), (80, 37), (89, 16), (70, 22), (40, 25), (18, 23)]
    q.polygon(hull, fill=(236, 186, 62, 255), outline=OL); q.line([(7, 26), (14, 35), (26, 39), (66, 39), (78, 33), (85, 23)], fill=(196, 134, 44, 255)); q.line([(12, 38), (24, 43), (66, 43), (80, 37)], fill=(176, 66, 52, 255), width=2)
    q.polygon([(6, 19), (18, 23), (40, 25), (70, 22), (88, 15), (70, 18), (40, 20), (20, 19)], fill=(118, 78, 50, 255), outline=OL); q.line([(5, 20), (18, 24), (40, 26), (70, 23), (88, 16)], fill=(255, 224, 120, 255)); q.rectangle([34, 19, 40, 24], fill=(170, 122, 78, 255), outline=OL); q.rectangle([56, 18, 62, 23], fill=(170, 122, 78, 255), outline=OL)
    if sheet:
        q.polygon([(1, 24), (10, 10), (30, 6), (56, 8), (78, 5), (91, 14), (90, 34), (82, 30), (74, 38), (62, 33), (50, 39), (38, 34), (26, 40), (14, 34), (5, 38)], fill=(214, 210, 200, 255), outline=OL)
        for p_ in ([(10, 12), (14, 24), (8, 34)], [(30, 8), (28, 24), (30, 36)], [(56, 10), (52, 24), (56, 34)], [(78, 8), (76, 22), (80, 30)]): q.line(p_, fill=(168, 164, 164, 255), width=2)
        q.line([(12, 11), (30, 8), (56, 10), (78, 7)], fill=(246, 244, 236, 255))
    if lamp: q.line([(86, 16), (86, 4)], fill=OL, width=2); q.rectangle([82, 0, 90, 9], fill=(110, 232, 206, 255), outline=OL); q.rectangle([84, 2, 86, 5], fill=(240, 255, 250, 255))
    return im.resize((184, 112), 0)
spr['bh_sheet'] = boat(True, False); spr['bh_tres'] = None; spr['bh_boat'] = boat(False, False); spr['bh_lit'] = boat(False, True); del spr['bh_tres']
im = Image.new('RGBA', (70, 44)); q = ImageDraw.Draw(im); q.rectangle([4, 22, 9, 43], fill=(98, 66, 42), outline=OL); q.rectangle([60, 22, 65, 43], fill=(98, 66, 42), outline=OL); q.rectangle([0, 14, 69, 23], fill=(150, 106, 68), outline=OL); q.line([(1, 15), (68, 15)], fill=(202, 158, 106)); q.rectangle([10, 5, 22, 14], fill=(176, 62, 52), outline=OL); q.rectangle([12, 7, 20, 8], fill=(238, 200, 180)); q.rectangle([30, 10, 46, 14], fill=(206, 176, 126), outline=OL); q.line([(52, 13), (60, 4)], fill=OL, width=3); q.line([(52, 13), (60, 4)], fill=(196, 202, 212)); spr['bh_bench'] = im.resize((140, 88), 0)
sheet = Image.new('RGBA', (560, 230)); x = y = 0; rects = {}
for k, im in spr.items():
    if x + im.width > 560: x, y = 0, y + 114
    sheet.paste(im, (x, y)); rects[k] = [x, y, im.width, im.height]; x += im.width + 2
sheet.save(OUT + '/shed.png')
for k in [k for k, v in at.items() if v['f'] == 'shed.png']: del at[k]
for k, r_ in rects.items(): assert k not in at, k; at[k] = {'f': 'shed.png', 'r': r_}
json.dump(at, open(OUT + '/atlas.json', 'w'), separators=(',', ':')); print(rects)
