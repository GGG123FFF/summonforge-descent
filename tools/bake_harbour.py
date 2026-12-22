#!/usr/bin/env python3
"""The three shores that are one screen big (v1.7): the pier at the end of the Harbour Road, Lantern Isle and the Skerry. Painted to match
Lantern Quay: the same sand (cut from art/cove_ground.png), sea and planks. Also art/harbour.png: the stone lantern, dark and
lit, and the ferry, rotten and mended. What's solid is in the code (blocked() in world_core.gd) and has to match.
  python3 -I tools/bake_harbour.py <project/art>"""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
OUT = sys.argv[1]; W, H = 1280, 720; at = json.load(open(OUT + '/atlas.json')); sheets = {}
def pc(k, sc=1.0, flip=False):
    a = at[k]; f = a['f']; sheets.setdefault(f, None)
    if sheets[f] is None: sheets[f] = Image.open(OUT + '/' + f).convert('RGBA')
    x, y, w, h = a['r']; i = sheets[f].crop((x, y, x + w, y + h)); i = i.resize((round(w * sc), round(h * sc)), 0) if sc != 1 else i
    return i.transpose(Image.FLIP_LEFT_RIGHT) if flip else i
def noise(cell, seed):
    r = np.random.RandomState(seed); gw, gh = W // cell + 2, H // cell + 2
    return np.asarray(Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC).crop((0, 0, W, H)), 'float32') / 255
def two(a): return np.repeat(np.repeat(a[::2, ::2], 2, 0), 2, 1)
yy, xx = np.mgrid[0:H, 0:W].astype('float32'); yy, xx = two(yy), two(xx)
dith = np.repeat(np.repeat(np.random.RandomState(4).rand(H // 2, W // 2), 2, 0), 2, 1).astype('float32')
cg = np.asarray(Image.open(OUT + '/cove_ground.png').convert('RGB')).astype('int16')
def cells(cols, rows):
    o = []
    for r in rows:
        for c in cols:
            t = cg[r * 32:r * 32 + 32, c * 32:c * 32 + 32]
            if t.shape == (32, 32, 3) and (t[..., 0] - t[..., 2]).min() > 30 and (t[..., 0] - t[..., 1]).min() > 4: o.append(t)
    return o
def lay(ts, seed):
    r = random.Random(seed); g = np.zeros((H + 32, W, 3), 'float32')
    for y in range(0, H, 32):
        for x in range(0, W, 32): g[y:y + 32, x:x + 32] = r.choice(ts)
    return g[:H]
DRY, WET = cells(range(1, 34), range(10, 15)), cells(range(1, 56), range(17, 32)); WET = [t for t in WET if t[..., 0].max() < 214 and t[..., 0].mean() > 150]; print(len(DRY), 'dry and', len(WET), 'wet pieces of sand')
def sea(d, seed):                                    # d: how far out from the shore, in pixels
    n = noise(60, seed) * .6 + noise(22, seed + 1) * .4; v = np.floor((np.clip(d / 330, 0, 1) ** .7 + (n - .5) * .16 + (dith - .5) * .07).clip(0, 1) * 10) / 10
    st = [(0, (112, 184, 172)), (.18, (74, 148, 148)), (.42, (52, 120, 128)), (.75, (38, 96, 112)), (1, (28, 76, 96))]
    g = np.stack([np.interp(v, [s[0] for s in st], [s[1][k] for s in st]) for k in range(3)], -1).astype('float32'); r = random.Random(seed)
    for _ in range(900):
        x, y = r.randrange(0, W - 30) // 2 * 2, r.randrange(0, H - 4) // 2 * 2
        if d[y, x] > 16: w = r.randrange(3, 10) * 2; g[y:y + 2, x:x + w] = g[y:y + 2, x:x + w] * .84 + np.array((190, 232, 226)) * .16
    return g
def shore(d, seed):                                  # d > 0 is water. Dry sand, a wet strip with a ragged edge, then the sea
    dry, wet = lay(DRY, seed), lay(WET, seed + 1) * np.array((.90, .90, .94)); g = np.where((d > -44 + dith * 24)[..., None], wet, dry); g = np.where((d > -13 + dith * 6)[..., None], g * .84, g); s = sea(d, seed + 2); return np.where((d > 0)[..., None], s, g)
def put(im, k, x, y, sc=1.0, flip=False, sh=True):
    i = pc(k, sc, flip) if isinstance(k, str) else k
    if sh: s = Image.new('RGBA', im.size); ImageDraw.Draw(s).ellipse([x - i.width * .36, y - i.width * .12, x + i.width * .42, y + i.width * .08], fill=(20, 30, 34, 80)); im.alpha_composite(s)
    X, Y = round(x - i.width / 2), round(y - i.height); l, t = max(0, -X), max(0, -Y)
    if l < i.width and t < i.height and X < W and Y < H: im.alpha_composite(i.crop((l, t, i.width, i.height)), (X + l, Y + t))
def surf(im, d):                                     # rocks standing in the water get a ring of white: done by drawing it under them
    return im
def rock(im, k, x, y, sc, flip=False, wet=True):
    if wet:
        q = ImageDraw.Draw(im); w = 30 * sc
        for g, c in ((9, (92, 164, 160)), (5, (206, 236, 230)), (1, (60, 118, 124))): q.ellipse([x - w - g, y - w * .42 - g * .6, x + w + g, y + w * .16 + g * .6], fill=c)
    put(im, k, x, y, sc, flip, not wet)
def planks(q, x0, y0, x1, y1, seed):
    r = random.Random(seed)
    for y in range(y0, y1, 12):
        c = r.randrange(-8, 9); b = (142 + c, 94 + c, 54 + c); q.rectangle([x0, y, x1 - 1, y + 11], fill=(66, 42, 26)); q.rectangle([x0, y, x1 - 1, y + 8], fill=b); q.rectangle([x0, y, x1 - 1, y + 1], fill=tuple(v + 24 for v in b))
        for _ in range((x1 - x0) // 34): u = r.randrange(x0, x1 - 16) // 2 * 2; q.rectangle([u, y + 4, u + r.randrange(3, 8) * 2, y + 5], fill=tuple(v - 16 for v in b))
        for u in (x0 + 6, x1 - 8): q.rectangle([u, y + 4, u + 1, y + 5], fill=(52, 36, 30))
        if r.random() < .3: u = r.randrange(x0 + 10, x1 - 10) // 2 * 2; q.rectangle([u, y, u + 1, y + 8], fill=(66, 42, 26))
def pile(q, x, y, h=26):
    q.rectangle([x - 6, y, x + 5, y + h], fill=(40, 26, 18)); q.rectangle([x - 4, y + 2, x + 3, y + h - 2], fill=(92, 60, 38)); q.rectangle([x - 4, y + 2, x - 3, y + h - 2], fill=(132, 90, 56)); q.rectangle([x - 6, y, x + 5, y + 3], fill=(176, 128, 80)); q.rectangle([x - 8, y + h - 2, x + 7, y + h], fill=(190, 226, 222))
def img(g): return Image.fromarray(np.dstack([g.clip(0, 255), np.full((H, W), 255.0)]).astype('uint8')).copy()
def tufts(im, seed, n, box, sc=(.6, 1.0)):
    r = random.Random(seed)
    for x, y in sorted(((r.uniform(box[0], box[2]), r.uniform(box[1], box[3])) for _ in range(n)), key=lambda p: p[1]): put(im, r.choice(['cl_tuft', 'cl_tuftg', 'cl_tuftg', 'cl_tuftb']), x, y, r.uniform(*sc), r.random() < .5, False)
def bits(im, d, seed, n):                            # weed and broken shell along the tide line
    r = random.Random(seed); px = im.load()
    for _ in range(n):
        x = r.randrange(0, W - 4) // 2 * 2; ys = [y for y in range(0, H - 4, 2) if -60 < d[y, x] < -44]
        if ys: y = r.choice(ys); c = r.choice([(96, 104, 58, 255), (122, 96, 58, 255), (226, 208, 176, 255), (74, 88, 60, 255)]); [px.__setitem__((x + a, y + b), c) for a in range(r.choice((2, 4))) for b in range(2)]
def save(im, n): im.convert('RGB').quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/room_%s.png' % n)

# ---- the harbour
d = 432 + 6 * np.sin(xx * .011 + .6) + 4 * np.sin(xx * .031) - yy; g = shore(d, 3); im = img(g); bits(im, d, 5, 900); q = ImageDraw.Draw(im)
s = Image.new('RGBA', (W, H)); sq = ImageDraw.Draw(s); sq.rectangle([606, 296, 702, 446], fill=(10, 34, 46, 90)); sq.rectangle([566, 300, 736, 366], fill=(10, 34, 46, 90)); im.alpha_composite(s); q = ImageDraw.Draw(im)
planks(q, 556, 284, 724, 356, 4); planks(q, 594, 356, 686, 464, 6); q.rectangle([594, 464, 685, 467], fill=(66, 42, 26))
q.rectangle([594, 356, 595, 463], fill=(66, 42, 26)); q.rectangle([684, 356, 685, 463], fill=(66, 42, 26))
for x, y in ((558, 344), (722, 344), (596, 400), (684, 400)): pile(q, x, y, 30)
for x in (572, 708): put(im, 'qy_bollard', x, 304, 1.0, sh=False)
q = ImageDraw.Draw(im)
for i in range(12): a = i / 12 * math.tau; q.rectangle([(x := int(668 + 12 * math.cos(a)) // 2 * 2), (y := int(340 + 6 * math.sin(a)) // 2 * 2), x + 3, y + 2], fill=(214, 184, 128) if i % 2 else (170, 138, 88))
for x, y, k, sc, f in ((92, 214, 'cv_rockB', 1.5, 0), (170, 268, 'cv_rockA', 1.1, 1), (58, 330, 'cv_rockA', 1.7, 0), (232, 404, 'cv_rockB', .9, 1)): rock(im, k, x, y, sc, f)
for i in range(9): t = i / 8; rock(im, ['cv_rockA', 'cv_rockB'][i % 2], 1236 - 70 * t + 26 * math.sin(i * 2.1), 90 + 350 * t, (1.6, 1.0, 1.35)[i % 3], i % 3 == 1, i < 8)        # the old breakwater, what's left of it
rock(im, 'cv_rockB', 1130, 400, 1.2); rock(im, 'cv_rockA', 1088, 446, .8, True, False)
q = ImageDraw.Draw(im); r = random.Random(12)            # the shingle path, and stone laid in it where it steepens
for _ in range(620):
    y = r.uniform(580, 718); w = 34 + (y - 580) * .22; x = 640 + r.gauss(0, .5) * w; c = r.randrange(-14, 14)
    if abs(x - 640) < w: x, y = int(x) // 2 * 2, int(y) // 2 * 2; b = r.choice(((150, 140, 130), (176, 160, 138), (126, 122, 124))); q.rectangle([x, y, x + 5, y + 4], fill=(110, 82, 58)); q.rectangle([x, y, x + 4, y + 2], fill=tuple(v + c for v in b))
for k, y in enumerate((606, 636, 666, 696)): w = 40 + k * 6; q.rectangle([640 - w, y, 640 + w, y + 13], fill=(74, 68, 70)); q.rectangle([642 - w, y, 638 + w, y + 8], fill=(156, 150, 146)); q.rectangle([642 - w, y, 638 + w, y + 1], fill=(192, 186, 178)); [q.rectangle([u, y + 2, u + 1, y + 8], fill=(108, 102, 102)) for u in (640 - w // 3 + k * 5, 640 + w // 2 - k * 4)]
for x0, x1, n in ((0, 540, 26), (740, 1280, 26)): tufts(im, x0 + 3, n, (x0, 650, x1, 722))
tufts(im, 9, 7, (0, 470, 250, 620)); tufts(im, 10, 7, (1030, 480, 1280, 640)); tufts(im, 11, 4, (300, 590, 520, 640), (.5, .7)); tufts(im, 14, 4, (760, 590, 980, 640), (.5, .7))
put(im, 'qy_net', 168, 528); put(im, 'qy_hull', 122, 650); put(im, 'qy_pots', 1120, 548); put(im, 'qy_pots', 1204, 590); put(im, 'cv_drift1', 1080, 616, 1.4)
save(im, 'harbour')

# ---- the Skerry: bare, bird-white, and nobody's idea of an island
def island(rx, ry): th = np.arctan2((yy - 470) / ry, (xx - 640) / rx); return th, (np.hypot((xx - 640) / rx, (yy - 470) / ry) - 1.02 - .018 * np.sin(th * 5 + 1) - .014 * np.sin(th * 9)) * 190
th, d = island(322, 174); g = shore(d, 43); im = img(g); bits(im, d, 8, 700)
for x, y, k, sc, f in ((120, 160, 'cv_rockB', 1.6, 0), (196, 208, 'cv_rockA', 1.0, 1), (250, 300, 'cv_rockB', 1.2, 1), (1010, 210, 'cv_rockA', 1.3, 0), (1080, 250, 'cv_rockB', 1.7, 1), (1160, 330, 'cv_rockA', 1.1, 0), (1150, 590, 'cv_rockB', 1.4, 0), (90, 560, 'cv_rockA', 1.5, 1), (232, 474, 'cv_rockB', .9, 0), (1040, 470, 'cv_rockA', 1.0, 1), (640, 150, 'cv_rockA', .9, 0)): rock(im, k, x, y, sc, f)
q = ImageDraw.Draw(im); r = random.Random(6)
for _ in range(150):                                       # shingle, and gulls have been here
    a = r.uniform(0, math.tau); k = r.uniform(.1, .92) ** .5; x, y = int(640 + 300 * k * math.cos(a)) // 2 * 2, int(470 + 156 * k * math.sin(a)) // 2 * 2; b = r.randrange(-14, 14); q.rectangle([x, y, x + 7, y + 6], fill=(140, 100, 66)); q.rectangle([x, y, x + 5, y + 3], fill=(162 + b, 150 + b, 142 + b)); q.rectangle([x, y, x + 5, y + 1], fill=(200 + b, 192 + b, 182 + b))
tufts(im, 41, 40, (450, 330, 850, 372), (.6, .9)); tufts(im, 42, 12, (440, 400, 840, 570), (.45, .6)); save(im, 'skerry')

# ---- Lantern Isle
th = np.arctan2((yy - 470) / 152, (xx - 640) / 292); e = np.hypot((xx - 640) / 292, (yy - 470) / 152); d = (e - 1.02 - .018 * np.sin(th * 5 + 1) - .014 * np.sin(th * 9)) * 190; g = shore(d, 23)
d2 = np.abs(d - 58 - 10 * np.sin(th * 7)); g[(d2 < 3 + 2 * dith) & (dith > .35)] = (150, 206, 198); im = img(g); bits(im, d, 7, 500)
for x, y, k, sc, f in ((214, 214, 'cv_rockA', 1.2, 0), (1090, 262, 'cv_rockB', 1.5, 1), (1144, 300, 'cv_rockA', 1.0, 0), (160, 520, 'cv_rockB', 1.4, 0), (1100, 560, 'cv_rockA', 1.1, 1), (346, 392, 'cv_rockA', 1.3, 1), (936, 404, 'cv_rockB', 1.4, 0), (980, 440, 'cv_rockA', .9, 0), (330, 560, 'cv_rockB', 1.0, 1)): rock(im, k, x, y, sc, f)
for x, y, k, sc in ((470, 356, 'cv_bush2', 1.0), (520, 348, 'cv_palm0', 1.0), (566, 344, 'cv_bush0', .8), (758, 346, 'cv_coco1', 1.0), (808, 356, 'cv_bush1', .9)): put(im, k, x, y, sc)
q = ImageDraw.Draw(im); r = random.Random(3); w2 = 46       # a ring of flags round the foot of the lantern, sunk and grown over
for i in range(46):
    a = r.uniform(0, math.tau); k = r.uniform(.2, 1); x, y = int(640 + 78 * k * math.cos(a)) // 2 * 2, int(436 + 34 * k * math.sin(a)) // 2 * 2; b = r.randrange(-12, 12); q.rectangle([x - 9, y - 5, x + 9, y + 6], fill=(150, 112, 74)); q.rectangle([x - 8, y - 5, x + 7, y + 3], fill=(158 + b, 150 + b, 140 + b)); q.rectangle([x - 8, y - 5, x + 7, y - 4], fill=(190 + b, 182 + b, 170 + b))
tufts(im, 31, 34, (440, 362, 840, 392), (.5, .8)); tufts(im, 32, 14, (420, 420, 860, 560), (.45, .65)); q = ImageDraw.Draw(im)
s = Image.new('RGBA', (W, H)); ImageDraw.Draw(s).rectangle([614, 606, 690, 724], fill=(10, 34, 46, 90)); im.alpha_composite(s); q = ImageDraw.Draw(im); planks(q, 604, 596, 676, 720, 8); [pile(q, x, y, 28) for x in (606, 674) for y in (626, 682)]
save(im, 'isle')

# ---- the lantern and the ferry
OL = (30, 24, 30, 255); spr = {}
def lantern(lit):
    im = Image.new('RGBA', (44, 92)); q = ImageDraw.Draw(im); r = random.Random(2)
    q.polygon([(4, 91), (8, 78), (35, 78), (39, 91)], fill=(116, 110, 112), outline=OL); q.polygon([(10, 78), (14, 42), (29, 42), (33, 78)], fill=(176, 168, 156), outline=OL)
    for j, y in enumerate(range(43, 78, 6)):
        a, b = 14 - (y - 42) * 4 // 36, 29 + (y - 42) * 4 // 36; q.line([(a + 1, y + 5), (b - 1, y + 5)], fill=(122, 114, 110)); q.line([(a + 1, y), (b - 1, y)], fill=(204, 196, 180)); [q.line([(u, y), (u, y + 4)], fill=(122, 114, 110)) for u in ((18 + j % 2 * 5), (27 - j % 2 * 5)) if a < u < b]
    for y in (80, 86): q.line([(8, y + 4), (35, y + 4)], fill=(82, 78, 82)); q.line([(9, y), (34, y)], fill=(156, 150, 148))
    for y in range(43, 90): [im.putpixel((x, y), tuple(int(v * .78) for v in im.getpixel((x, y))[:3]) + (255,)) for x in range(27, 38) if im.getpixel((x, y))[3] and im.getpixel((x, y)) != OL]
    q.rectangle([8, 37, 35, 42], fill=(140, 132, 126), outline=OL); q.line([(9, 38), (34, 38)], fill=(196, 188, 176))
    gl = (255, 214, 104) if lit else (96, 122, 128); q.rectangle([11, 14, 32, 37], fill=gl, outline=OL); q.rectangle([17, 18, 26, 35], fill=(255, 246, 204) if lit else (76, 98, 106))
    if lit: q.polygon([(21, 20), (25, 28), (22, 34), (18, 28)], fill=(255, 176, 66))
    else: q.line([(14, 18), (18, 24)], fill=(170, 194, 196)); q.line([(25, 30), (29, 24), (27, 21)], fill=(58, 70, 78))
    for x in (11, 21, 32): q.line([(x, 14), (x, 37)], fill=(64, 54, 56))
    q.polygon([(6, 14), (15, 4), (28, 4), (37, 14)], fill=(96, 118, 110), outline=OL); q.line([(15, 5), (9, 12)], fill=(142, 168, 154)); q.rectangle([19, 0, 24, 4], fill=(206, 160, 74), outline=OL); return im.resize((88, 184), 0)
def ferry(ok):
    im = Image.new('RGBA', (96, 60)); q = ImageDraw.Draw(im); hull, rim, ins = ((62, 122, 108), (240, 222, 178), (150, 106, 68)) if ok else ((108, 92, 78), (140, 124, 106), (78, 60, 50))
    q.polygon([(2, 26), (9, 46), (20, 53), (74, 53), (86, 45), (94, 24), (76, 31), (22, 32)], fill=hull, outline=OL)
    for k in (4, 9, 14): q.line([(5 + k // 2, 28 + k), (22, 34 + k), (76, 33 + k), (91 - k // 2, 27 + k)], fill=tuple(int(v * .78) for v in hull))
    q.polygon([(2, 25), (12, 22), (84, 21), (94, 23), (76, 31), (22, 32)], fill=ins, outline=OL); q.line([(3, 26), (22, 33), (76, 32), (93, 24)], fill=rim, width=2)
    for x in (30, 48, 66): q.rectangle([x, 23, x + 5, 30], fill=(188, 140, 90) if ok else (98, 78, 64), outline=OL)
    if ok:
        q.rectangle([12, 3, 14, 26], fill=(128, 88, 56), outline=OL); q.rectangle([9, 3, 17, 12], fill=(70, 58, 52), outline=OL); q.rectangle([11, 5, 15, 10], fill=(255, 216, 110)); q.line([(84, 24), (90, 4)], fill=(128, 88, 56), width=2); q.polygon([(90, 4), (78, 8), (88, 12)], fill=(206, 78, 66), outline=OL); q.line([(24, 46), (74, 45)], fill=rim)
        for x in (28, 50, 72): q.ellipse([x - 4, 34, x + 4, 42], fill=(230, 222, 200), outline=OL); q.ellipse([x - 1, 37, x + 1, 39], fill=OL)
    else:
        q.polygon([(34, 40), (42, 37), (50, 41), (46, 48), (37, 47)], fill=(34, 26, 28)); q.line([(60, 36), (64, 50)], fill=(34, 26, 28), width=2); q.line([(16, 38), (22, 48)], fill=(34, 26, 28)); q.line([(84, 24), (87, 12)], fill=(98, 78, 64), width=2)
        for x, y in ((24, 50), (54, 51), (70, 49), (80, 44)): q.rectangle([x, y, x + 6, y + 2], fill=(92, 116, 72))
    return im.resize((192, 120), 0)
spr = {'hb_tower': lantern(False), 'hb_tower_on': lantern(True), 'hb_ferry': ferry(True), 'hb_ferry_rot': ferry(False)}
sheet = Image.new('RGBA', (380, 310)); rects = {}
for (k, i), (x, y) in zip(spr.items(), ((0, 0), (90, 0), (182, 0), (182, 122))): sheet.paste(i, (x, y)); rects[k] = [x, y, i.width, i.height]
sheet = sheet.crop((0, 0, 376, 244)); sheet.save(OUT + '/harbour.png'); at = json.load(open(OUT + '/atlas.json'))
for k in [k for k, v in at.items() if v['f'] == 'harbour.png']: del at[k]
for k, r_ in rects.items(): assert k not in at, k; at[k] = {'f': 'harbour.png', 'r': r_}
json.dump(at, open(OUT + '/atlas.json', 'w'), separators=(',', ':'))
if len(sys.argv) > 2:
    a, b = [Image.open(OUT + '/room_%s.png' % n).convert('RGBA') for n in ('harbour', 'isle')]
    for i, t, x, y in ((a, spr['hb_tower'], 886, 268), (a, spr['hb_ferry_rot'], 376, 300), (b, spr['hb_tower_on'], 596, 256), (b, spr['hb_ferry'], 690, 560)): i.alpha_composite(t, (x, y))
    m = Image.new('RGB', (2560, 720)); m.paste(a.convert('RGB'), (0, 0)); m.paste(b.convert('RGB'), (1280, 0)); m.save(sys.argv[2])
