#!/usr/bin/env python3
"""Bakes Lantern Quay's art (v0.63): art/quay_sand.png (the beach under the quay wall) and art/quay.png (the
lighthouse, Odo's boat on trestles and afloat, the derrick, a net rack, lobster pots, bollards and the quay wall),
and writes the qy_* rects into art/atlas.json.
  python3 -I tools/bake_quay.py <Craftland Tropical Terrain/32x32> <project/art>
The sand is Craftland Tropical, a supplied pack. The sprites are drawn here, at half size and doubled."""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
TROP, OUT = sys.argv[1:3]
lev = Image.open(TROP + '/CL_Tropical_MainLev.png').convert('RGBA')
rnd = random.Random(63)
def cut(im, x, y, w=32, h=32): return im.crop((x, y, x + w, y + h))

# ---- the sand: x 3488..5440, y 4312..4568 in the world. Its top edge is ragged; the sea is drawn over its foot
W, H, X0, Y0 = 1952, 256, 3488, 4312
def fill(tiles, seed):
    r = random.Random(seed); im = Image.new('RGBA', (W, H))
    for y in range(0, H, 32):
        for x in range(0, W, 32): im.paste(r.choice(tiles), (x, y))
    return im
light = fill([cut(lev, x, y) for x in (64, 96) for y in (64, 96)] * 6 + [cut(lev, 1632 + 32 * i, 1216 + 32 * j) for i in range(4) for j in range(4)], 1)
dark = fill([cut(lev, 384 + x, 64 + y) for x in (0, 32) for y in (0, 32)] * 6 + [cut(lev, 1632 + 32 * i, 1344 + 32 * j) for i in range(4) for j in range(4)], 2)
def sea(x): return 4476.0 + 22.0 * math.sin(x * 0.006) + 12.0 * math.sin(x * 0.019 + 1.0)      # sea_y in world_land.gd
xs = np.arange(W) + X0
sy = np.array([sea(x) for x in xs])[None, :]
yy = (np.arange(H) + Y0)[:, None]
dith = np.repeat(np.repeat(np.random.RandomState(4).rand(H // 2, W // 2), 2, 0), 2, 1)
g = np.asarray(light).copy(); d = np.asarray(dark).astype('float32'); d[..., :3] *= (0.84, 0.84, 0.88)
wet = (yy - sy + 44 + dith * 26 - 13) > 0
g[wet] = d.clip(0, 255).astype('uint8')[wet]
top = 4326 + 7 * np.sin(xs * 0.021) + 5 * np.sin(xs * 0.057 + 1)
g[(yy - top[None, :] + dith * 14 - 7) < 0] = 0
side = 40 + 14 * np.sin((np.arange(H) + Y0) * 0.05)[:, None] + dith[:, :1] * 0       # and a ragged west side, by the river's mouth
g[(np.arange(W)[None, :] - side + dith * 16 - 8) < 0] = 0
sand = Image.fromarray(g).copy(); px = sand.load()
for x in range(0, W, 2):            # the tide line: weed and broken shell
    y = int(sea(x + X0)) - Y0 - 46 + int(5 * math.sin(x * 0.05))
    if rnd.random() < 0.5 and 0 < y < H - 4 and px[x, y][3]:
        c = rnd.choice([(96, 104, 58, 255), (122, 96, 58, 255), (214, 196, 160, 255), (74, 88, 60, 255)])
        for a in range(2):
            for b in range(2): px[x + a, y + (rnd.randrange(3) - 1) * 2 + b] = c
tufts = [cut(lev, 512 + 32 * i, 1248 + 32 * j) for i in range(4) for j in range(2)]
for i in range(54): sand.alpha_composite(rnd.choice(tufts), (rnd.randrange(0, W - 32), int(18 + abs(rnd.gauss(0, 12)))))
sand.save(OUT + '/quay_sand.png')

# ---- the sprites
spr = {}
def add(k, im):
    im = im.crop(im.getbbox()); spr[k] = im.resize((im.width * 2, im.height * 2), 0)
def new(w, h):
    im = Image.new('RGBA', (w, h)); return im, ImageDraw.Draw(im)
INK = (32, 24, 28, 255)
def mix(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)

# the lighthouse: a tapering white tower with two red bands, on a stone foot, with a gallery and a lamp room
im, dr = new(64, 124); cx = 32
STO, STL, STD = (138, 132, 126, 255), (172, 166, 156, 255), (96, 90, 92, 255)
def tower(y, y0=34, y1=106): return 11 + (y - y0) * 7.0 / (y1 - y0)
for y in range(34, 107):
    w = tower(y); band = 48 <= y < 60 or 76 <= y < 89
    base = (188, 62, 52) if band else (232, 224, 206)
    for x in range(int(cx - w), int(cx + w) + 1):
        t = (x - cx + w) / (2 * w)                                  # lit from the left, in four flat steps
        sh = [1.0, 0.97, 0.86, 0.70][min(3, int(t * 4.2))] * (1.05 if t < 0.12 else 1.0)
        if (y % 6 == 0 and (x + (y // 6) * 5) % 9 < 6) and not t < 0.05: sh *= 0.93     # courses of stone
        im.putpixel((x, y), tuple(min(255, int(c * sh)) for c in base) + (255,))
    im.putpixel((int(cx - w) - 1, y), INK); im.putpixel((int(cx + w) + 1, y), INK)
for y in range(100, 118):                                              # the stone foot
    w = 20 + (y - 100) // 6
    for x in range(cx - w, cx + w + 1):
        c = STL if y == 100 else (STD if (y - 100) % 6 == 5 or (x + ((y - 100) // 6) * 5) % 10 == 0 else (STO if x < cx + 8 else mix(STO, STD, 0.5)))
        im.putpixel((x, y), c)
    im.putpixel((cx - w - 1, y), INK); im.putpixel((cx + w + 1, y), INK)
dr.line([(cx - 20, 99), (cx + 20, 99)], fill=INK); dr.line([(cx - 23, 118), (cx + 23, 118)], fill=INK)
dr.rectangle([cx - 6, 96, cx + 6, 117], fill=INK); dr.rectangle([cx - 5, 98, cx + 5, 117], fill=(104, 66, 40, 255))      # the door
dr.arc([cx - 6, 91, cx + 6, 103], 180, 360, fill=INK); dr.pieslice([cx - 5, 92, cx + 5, 104], 180, 360, fill=(104, 66, 40, 255))
for x in (cx - 2, cx + 2): dr.line([(x, 95), (x, 117)], fill=(74, 46, 30, 255))
dr.point((cx + 3, 108), fill=(226, 184, 92, 255))
for y in (66, 42):                                                     # windows
    dr.rectangle([cx - 3, y - 4, cx + 3, y + 4], fill=INK); dr.rectangle([cx - 2, y - 3, cx + 2, y + 3], fill=(86, 132, 150, 255)); dr.line([(cx, y - 3), (cx, y + 3)], fill=INK); dr.point((cx - 1, y - 2), fill=(206, 232, 232, 255))
dr.rectangle([cx - 16, 30, cx + 16, 34], fill=INK); dr.rectangle([cx - 15, 31, cx + 15, 32], fill=STL); dr.line([(cx - 15, 33), (cx + 15, 33)], fill=STD)     # the gallery
for x in range(cx - 15, cx + 16, 5): dr.line([(x, 24), (x, 30)], fill=INK)
dr.line([(cx - 15, 24), (cx + 15, 24)], fill=INK)
im2 = im.copy()
for (tgt, glass, hot) in ((im, (92, 118, 124, 255), (150, 178, 178, 255)), (im2, (255, 214, 110, 255), (255, 246, 206, 255))):
    q = ImageDraw.Draw(tgt)
    q.rectangle([cx - 9, 14, cx + 9, 30], fill=INK); q.rectangle([cx - 8, 15, cx + 8, 29], fill=glass); q.rectangle([cx - 3, 17, cx + 2, 28], fill=hot)
    for x in (cx - 5, cx + 5): q.line([(x, 15), (x, 29)], fill=INK)
    q.polygon([(cx - 12, 14), (cx - 5, 5), (cx + 5, 5), (cx + 12, 14)], fill=(150, 48, 44, 255), outline=INK); q.line([(cx - 9, 12), (cx - 4, 6)], fill=(206, 92, 74, 255))
    q.rectangle([cx - 1, 0, cx + 1, 5], fill=INK); q.point((cx, 1), fill=(226, 184, 92, 255))
add('qy_light', im); add('qy_light_on', im2)

# Odo's boat: clinker-built, tubby, one mast. Bare on her trestles, then afloat with a sail and lanterns
O, D, M, L, P = (38, 24, 18, 255), (78, 48, 32, 255), (118, 76, 46, 255), (156, 108, 66, 255), (190, 142, 92, 255)
def boat(done):
    im, dr = new(116, 96); by = 14
    hull = [(6, 44 + by), (14, 62 + by), (26, 72 + by), (86, 72 + by), (100, 62 + by), (110, 38 + by), (98, 45 + by), (78, 50 + by), (42, 51 + by), (20, 48 + by)]
    paint = (62, 104, 118, 255); pl = (92, 140, 150, 255); pd = (42, 74, 88, 255)
    dr.polygon(hull, fill=paint if done else M, outline=O)
    for i, y in enumerate((57, 62, 67)):
        pts = [(12 + i * 5, y - 5 + by), (30, y + by), (56, y + 1 + by), (84, y + by), (104 - i * 4, y - 9 + by)]
        dr.line(pts, fill=pd if done else D); dr.line([(a, b + 1) for a, b in pts], fill=pl if done else L)
    dr.line([(6, 44 + by), (20, 48 + by), (42, 51 + by), (78, 50 + by), (98, 45 + by), (110, 38 + by)], fill=O, width=4)
    dr.line([(7, 43 + by), (20, 47 + by), (42, 50 + by), (78, 49 + by), (98, 44 + by), (109, 38 + by)], fill=(226, 208, 170, 255) if done else P, width=2)
    if not done:                                                       # ribs still showing where the top planks aren't on
        for x in (30, 42, 54, 66, 78): dr.line([(x, 50 + by), (x - 1, 42 + by)], fill=O, width=3); dr.line([(x, 50 + by), (x - 1, 43 + by)], fill=L)
        for x in (28, 84):                                             # trestles
            for s in (-1, 1): dr.line([(x, 70 + by), (x + s * 8, 80 + by)], fill=O, width=4); dr.line([(x, 70 + by), (x + s * 8, 79 + by)], fill=M, width=2)
            dr.line([(x - 11, 71 + by), (x + 11, 71 + by)], fill=O, width=4); dr.line([(x - 10, 71 + by), (x + 10, 71 + by)], fill=L, width=2)
        return im
    dr.rectangle([24, 38 + by, 40, 50 + by], fill=O); dr.rectangle([25, 39 + by, 39, 50 + by], fill=(206, 188, 150, 255)); dr.rectangle([23, 36 + by, 41, 38 + by], fill=(150, 48, 44, 255), outline=O)   # a cuddy to sit in
    dr.rectangle([29, 42 + by, 35, 47 + by], fill=(86, 132, 150, 255), outline=O)
    dr.line([(60, 50 + by), (60, 2)], fill=O, width=4); dr.line([(60, 50 + by), (60, 3)], fill=L, width=2)
    sail = [(62, 8), (63, 44 + by), (100, 40 + by), (86, 26)]; dr.polygon(sail, fill=(232, 220, 192, 255), outline=O)
    dr.polygon([(64, 14), (64, 24), (92, 34), (84, 26)], fill=(196, 78, 62, 255)); dr.line([(64, 40), (98, 46)], fill=(206, 190, 158, 255)); dr.line([(64, 30), (93, 38)], fill=(206, 190, 158, 255))
    dr.line(sail + [sail[0]], fill=O); dr.line([(58, 6), (12, 42 + by)], fill=O); dr.line([(62, 6), (108, 36 + by)], fill=O)
    for x, y in ((48, 15), (36, 24), (24, 34)):                        # lanterns down the forestay
        dr.rectangle([x - 2, y, x + 2, y + 5], fill=O); dr.rectangle([x - 1, y + 1, x + 1, y + 4], fill=(255, 214, 110, 255)); dr.point((x, y + 2), fill=(255, 246, 206, 255))
    dr.polygon([(60, 0), (60, 5), (70, 3)], fill=(196, 78, 62, 255), outline=O)
    return im
add('qy_hull', boat(False)); add('qy_boat', boat(True))

# the derrick
im, dr = new(64, 76)
dr.line([(16, 72), (16, 10)], fill=O, width=6); dr.line([(16, 71), (16, 11)], fill=M, width=4); dr.line([(15, 71), (15, 11)], fill=L)
dr.line([(17, 54), (54, 14)], fill=O, width=5); dr.line([(18, 53), (53, 15)], fill=M, width=3); dr.line([(18, 52), (52, 15)], fill=P)
dr.line([(16, 11), (53, 15)], fill=(60, 50, 44, 255)); dr.line([(53, 16), (53, 40)], fill=(60, 50, 44, 255))
dr.ellipse([48, 41, 58, 49], fill=O); dr.ellipse([49, 42, 57, 48], fill=(206, 180, 136, 255)); dr.line([(52, 40), (55, 40)], fill=O)      # a sack (v4.7: it was a crate, and there are none in the valley)
dr.rectangle([8, 60, 24, 74], fill=O); dr.rectangle([9, 61, 23, 73], fill=STO); dr.line([(9, 61), (23, 61)], fill=STL); dr.line([(9, 67), (23, 67)], fill=STD); dr.line([(16, 61), (16, 67)], fill=STD); dr.line([(12, 67), (12, 73)], fill=STD); dr.line([(20, 67), (20, 73)], fill=STD)
dr.ellipse([20, 50, 28, 58], fill=O); dr.ellipse([21, 51, 27, 57], fill=(120, 116, 116, 255)); dr.point((24, 54), fill=O)
add('qy_crane', im)

# a net hung out to dry, with cork floats
im, dr = new(70, 40)
for x in (4, 64): dr.line([(x, 4), (x, 38)], fill=O, width=4); dr.line([(x, 5), (x, 37)], fill=M, width=2)
dr.line([(4, 7), (64, 7)], fill=O, width=3); dr.line([(4, 7), (64, 7)], fill=L)
sag = lambda x: 24 + 8 * math.sin((x - 6) / 56.0 * math.pi) + 2 * math.sin(x * 0.7)
for x in range(7, 63):
    for y in range(9, int(sag(x))):
        if (x + y) % 5 == 0 or (x - y) % 5 == 0: im.putpixel((x, y), (112, 132, 104, 255) if (x + y) % 10 else (78, 98, 78, 255))
for x in range(9, 62, 7): dr.ellipse([x - 1, sag(x) - 1, x + 2, sag(x) + 2], fill=(196, 118, 62, 255), outline=O)
add('qy_net', im)

# lobster pots, two and one on top
im, dr = new(48, 36)
def pot(x, y):
    dr.pieslice([x, y, x + 21, y + 26], 180, 360, fill=O); dr.rectangle([x, y + 12, x + 21, y + 15], fill=O)
    dr.pieslice([x + 1, y + 1, x + 20, y + 25], 180, 360, fill=(70, 54, 44, 255))
    for k in range(3, 20, 4): dr.line([(x + k, y + 13), (x + k, y + 13 - int(11 * math.sin(k / 21.0 * math.pi)))], fill=L)
    for yy_ in (5, 9): dr.line([(x + 4, y + yy_), (x + 17, y + yy_)], fill=P)
    dr.line([(x, y + 13), (x + 21, y + 13)], fill=P)
pot(1, 19); pot(24, 19); pot(12, 4)
add('qy_pots', im)

im, dr = new(16, 18)                                                  # a bollard with a turn of rope
dr.rectangle([4, 3, 11, 16], fill=O); dr.rectangle([5, 4, 10, 15], fill=(84, 82, 90, 255)); dr.line([(5, 4), (5, 15)], fill=(128, 126, 132, 255))
dr.rectangle([2, 1, 13, 5], fill=O); dr.rectangle([3, 2, 12, 4], fill=(104, 102, 110, 255)); dr.line([(3, 2), (12, 2)], fill=(152, 150, 154, 255))
for y in (9, 11): dr.line([(3, y), (12, y)], fill=(206, 176, 118, 255))
add('qy_bollard', im)

# the quay wall: one 64px length of coping and dressed stone (tiles sideways)
im, dr = new(32, 12)
dr.rectangle([0, 0, 31, 3], fill=STL); dr.line([(0, 0), (31, 0)], fill=(196, 190, 178, 255)); dr.line([(0, 4), (31, 4)], fill=(66, 60, 64, 255))
dr.rectangle([0, 5, 31, 11], fill=STO)
for x in (10, 26): dr.line([(x, 5), (x, 8)], fill=STD)
for x in (2, 18): dr.line([(x, 9), (x, 11)], fill=STD)
dr.line([(0, 8), (31, 8)], fill=STD); dr.line([(15, 0), (15, 3)], fill=STD); dr.line([(31, 0), (31, 3)], fill=STD); dr.line([(0, 11), (31, 11)], fill=(66, 60, 64, 255))
spr['qy_wall'] = im.resize((64, 24), 0)

sheet = Image.new('RGBA', (512, 520)); x = y = 2; rh = 0; rect = {}
for k, s in sorted(spr.items(), key=lambda t: -t[1].height):
    if x + s.width + 2 > 512: x = 2; y += rh + 2; rh = 0
    sheet.paste(s, (x, y)); rect[k] = [x, y, s.width, s.height]; x += s.width + 2; rh = max(rh, s.height)
sheet = sheet.crop((0, 0, 512, y + rh + 2)); sheet.save(OUT + '/quay.png')
p = OUT + '/atlas.json'; at = json.load(open(p))
for k in [k for k in at if k.startswith('qy_')]: del at[k]
for k, r in rect.items(): at[k] = {'f': 'quay.png', 'r': r}
json.dump(at, open(p, 'w'), separators=(',', ':')); print(rect)
