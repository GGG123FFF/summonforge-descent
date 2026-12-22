#!/usr/bin/env python3
"""Bakes Tidal Cove's art (v0.61): art/cove_ground.png (the still ground) and art/cove.png (palms, driftwood,
rocks, the cave mouth, the wreck, shells, rock-pool fish), and writes the cv_* / f_i_* rects into art/atlas.json.
  python3 -I tools/bake_cove.py <Craftland Tropical Terrain/32x32> <Pixel Reef Fish/Content> <project/art>
Craftland Tropical Terrain and Pixel Reef Fish are supplied packs; shells and the wreck are drawn here."""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw

TROP, REEF, OUT = sys.argv[1:4]
lev = Image.open(TROP + '/CL_Tropical_MainLev.png').convert('RGBA')
wat = Image.open(TROP + '/CL_Tropical_WaterEnv.png').convert('RGBA')
crp = Image.open(TROP + '/CL_Tropical_Crops_Mining.png').convert('RGBA')
W, H = 1792, 1024
rnd = random.Random(61)

def cut(im, x, y, w=32, h=32): return im.crop((x, y, x + w, y + h))

# ---- the ground
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2
    g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC)
    return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0

def fill(tiles, seed):
    r = random.Random(seed); im = Image.new('RGBA', (W, H))
    for y in range(0, H, 32):
        for x in range(0, W, 32): im.paste(r.choice(tiles), (x, y))
    return im
plain = [cut(lev, x, y) for x in (64, 96) for y in (64, 96)]
speck = [cut(lev, 1632 + 32 * i, 1216 + 32 * j) for i in range(4) for j in range(4)]
light = fill(plain * 6 + speck, 1)
dplain = [cut(lev, 384 + x, 64 + y) for x in (0, 32) for y in (0, 32)]
dspeck = [cut(lev, 1632 + 32 * i, 1344 + 32 * j) for i in range(4) for j in range(4)]
dark = fill(dplain * 6 + dspeck, 2)

def shore_hi(x):
    k = min(1.0, max(0.0, (x - 1110.0) / 190.0)); k = k * k * (3 - 2 * k)
    return (560.0 + 26.0 * math.sin(x * 0.006) + 12.0 * math.sin(x * 0.017 + 1.0)) * (1 - k) + 150.0 * k
hi = np.array([shore_hi(x) for x in range(W)], dtype='float32')[None, :]
yy = np.arange(H, dtype='float32')[:, None]
# wet sand below the high-tide mark: broken up at 2px so it dithers like the rest of the art
n = noise(W, H, 40, 3) * 60 + np.repeat(np.repeat(np.random.RandomState(4).rand(H // 2, W // 2), 2, 0), 2, 1) * 22
wet = (yy - hi + n - 40.0) > 0
g = np.asarray(light).copy(); d = np.asarray(dark).astype('float32')
depth = np.clip((yy - 500.0) / 460.0, 0, 1)[..., None] * np.ones((1, W, 1))
d[..., :3] = d[..., :3] * (np.array([0.80, 0.80, 0.84]) - depth * 0.16)
g[wet] = d.clip(0, 255).astype('uint8')[wet]
ground = Image.fromarray(g).copy()
# tide marks: a line of weed and broken shell where high water stops
px = ground.load()
for x in range(0, W, 2):
    y = int(shore_hi(x)) - 16 + int(5 * math.sin(x * 0.05))
    if rnd.random() < 0.62 and 0 < y < H - 4:
        c = rnd.choice([(96, 104, 58, 255), (122, 96, 58, 255), (214, 196, 160, 255), (74, 88, 60, 255)])
        for a in range(2):
            for b in range(2): px[x + a, y + (rnd.randrange(3) - 1) * 2 + b] = c
# grass creeping down from the cliff foot (loose tufts on sand)
tufts = [cut(lev, 512 + 32 * i, 1248 + 32 * j) for i in range(4) for j in range(2)]
for i in range(170):
    x = rnd.randrange(0, 1130); y = int(180 + abs(rnd.gauss(0, 46)))
    ground.alpha_composite(rnd.choice(tufts), (x, y))
# the cliff: turf, lip and face, out of Craftland's own block
CX, foot = 640, 176
for x in range(0, W, 128):
    ground.paste(cut(lev, CX + 32, 64, 128, 64), (x, 0))
    ground.paste(cut(lev, CX + 32, 160, 128, 32), (x, 48), cut(lev, CX + 32, 160, 128, 32))
    ground.paste(cut(lev, CX + 32, 192, 128, 96), (x, 80), cut(lev, CX + 32, 192, 128, 96))
shade = Image.new('RGBA', (W, 30))
sd = ImageDraw.Draw(shade)
for i in range(15): sd.rectangle([0, i * 2, W, i * 2 + 1], fill=(40, 26, 18, int(110 * (1 - i / 15.0))))
ground.alpha_composite(shade, (0, foot - 4))
# two headlands: the cave's inlet lies between them
block = cut(lev, CX, 0, 192, 288)
for hx in (1140, 1636): ground.alpha_composite(block, (hx, -8))
ground.paste(cut(lev, CX + 32, 64, 128, 64), (1172, 0)); ground.paste(cut(lev, CX + 32, 64, 128, 64), (1664, 0))
# rock pools, sunk in the flats
def pool(w, h):
    im = Image.new('RGBA', (w * 32, h * 32)); ox, oy = 640, 512
    for j in range(h):
        for i in range(w):
            tx = 0 if i == 0 else (4 if i == w - 1 else 1 + (i % 3)); ty = 0 if j == 0 else (4 if j == h - 1 else 1 + (j % 3))
            im.paste(cut(wat, ox + tx * 32, oy + ty * 32), (i * 32, j * 32))
    return im
POOLS = [(400, 700, 5, 3), (930, 690, 4, 3), (1250, 560, 5, 3), (1590, 480, 4, 3)]
rocks = [cut(crp, 930 + 32 * i, 384, 32, 32) for i in range(3)] + [cut(crp, 935, 355, 25, 26), cut(crp, 965, 355, 28, 26), cut(crp, 996, 355, 28, 26)]
rocks = [r.crop(r.getbbox()) for r in rocks]
for (cx, cy, w, h) in POOLS:
    p = pool(w, h); a = np.asarray(p).astype('float32'); a[..., :3] *= (0.86, 0.96, 1.0); p = Image.fromarray(a.clip(0, 255).astype('uint8'))
    ground.alpha_composite(p, (cx - w * 16, cy - h * 16))
    for k in range(15):      # rocks in clumps, with gaps you can see the water through
        an = rnd.choice([0.4, 2.5, 3.6, 5.6]) + rnd.gauss(0, 0.42); r = rnd.choice(rocks); q = 1.0 + rnd.random() * 0.22
        ground.alpha_composite(r, (int(cx + math.cos(an) * w * 15 * q - r.width / 2), int(cy + math.sin(an) * h * 15 * q - r.height / 2)))
# loose stones along the cliff foot and the flats
for i in range(46):
    x = rnd.randrange(20, W - 40); y = rnd.choice([rnd.randrange(182, 214), rnd.randrange(600, 1000)])
    if 1130 < x < 1840 and y < 300: continue
    ground.alpha_composite(rnd.choice(rocks), (x, y))
ground.convert('RGB').quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/cove_ground.png')

# ---- the sprites
spr = {}
def add(k, im):
    b = im.getbbox(); spr[k] = im.crop(b)
add('cv_palm0', cut(crp, 270, 14, 126, 176)); add('cv_palm1', cut(crp, 432, 14, 126, 176))
add('cv_coco0', cut(crp, 284, 196, 106, 150)); add('cv_coco1', cut(crp, 410, 196, 106, 150))
add('cv_bush0', cut(lev, 1858, 236, 88, 84)); add('cv_bush1', cut(lev, 1954, 236, 88, 84)); add('cv_bush2', cut(lev, 1922, 356, 60, 54))
add('cv_rockA', cut(crp, 1026, 356, 62, 58)); add('cv_rockB', cut(crp, 1026, 418, 62, 58))
add('cv_drift0', cut(crp, 834, 386, 28, 28)); add('cv_drift1', cut(crp, 898, 416, 28, 32)); add('cv_drift2', cut(crp, 800, 418, 32, 28))
add('cv_coconut', cut(crp, 2, 258, 28, 30)); add('cv_cave', cut(wat, 1120, 672, 96, 64))

# the wreck, drawn at half size and doubled like the rest of the art
w = Image.new('RGBA', (104, 74)); dr = ImageDraw.Draw(w)
O, D, M, L, P = (38, 24, 18, 255), (74, 46, 30, 255), (112, 72, 44, 255), (150, 102, 62, 255), (184, 136, 88, 255)
hull = [(4, 34), (12, 58), (24, 66), (78, 68), (92, 60), (101, 26), (92, 32), (76, 40), (40, 43), (16, 38)]
dr.polygon(hull, fill=M, outline=O)
inner = [(12, 38), (18, 47), (40, 51), (74, 49), (92, 36), (76, 41), (40, 44)]
dr.polygon(inner, fill=(46, 30, 24, 255), outline=O)
for i, y in enumerate((52, 57, 62)):   # planks follow the sheer
    pts = [(9 + i * 3, y - 6), (24, y), (52, y + 2), (78, y), (95 - i * 3, y - 10)]
    dr.line(pts, fill=D); dr.line([(a, b + 1) for a, b in pts], fill=L if i == 0 else M)
for x in (24, 36, 48, 60, 72, 84):     # ribs, some snapped
    top = {24: 26, 36: 20, 48: 30, 60: 18, 72: 24, 84: 19}[x]
    dr.line([(x, 47), (x - 2, top + 8), (x, top)], fill=O, width=5); dr.line([(x, 46), (x - 2, top + 8), (x, top + 1)], fill=L, width=3); dr.line([(x - 1, 46), (x - 3, top + 8), (x - 1, top + 2)], fill=P)
dr.polygon([(50, 63), (62, 54), (70, 64), (66, 70), (54, 70)], fill=(30, 20, 18, 255), outline=O)   # the hole
dr.line([(56, 60), (60, 66)], fill=M); dr.line([(66, 60), (62, 66)], fill=M)
dr.line([(44, 46), (30, 4)], fill=O, width=6); dr.line([(44, 45), (30, 5)], fill=M, width=4); dr.line([(42, 44), (29, 5)], fill=P)   # the mast
dr.line([(22, 14), (42, 8)], fill=O, width=4); dr.line([(23, 14), (41, 8)], fill=L, width=2)
dr.polygon([(24, 15), (39, 10), (41, 22), (36, 19), (34, 28), (29, 21), (26, 25)], fill=(206, 194, 168, 255), outline=(96, 84, 70, 255))
dr.line([(29, 15), (31, 20)], fill=(168, 152, 124, 255)); dr.line([(35, 13), (36, 18)], fill=(168, 152, 124, 255))
for x, y in ((16, 60), (30, 64), (84, 62), (40, 66), (74, 66)):      # weed and barnacles
    dr.line([(x, y), (x + rnd.randrange(-1, 2), y + 4)], fill=(78, 110, 62, 255), width=2)
for i in range(26):
    x, y = rnd.randrange(14, 92), rnd.randrange(54, 66)
    if w.getpixel((x, y)) in (M, L, D): w.putpixel((x, y), rnd.choice([(196, 186, 164, 255), (88, 118, 70, 255)]))
bed = np.asarray(dark.crop((0, 0, 104, 74))).astype('float32') * np.array([0.77, 0.77, 0.80, 1.0])   # bedded in the wet sand it lies on
for x in range(0, 104):
    y = int(66 - 3 * math.sin(x * 0.09) + (abs(x - 52) / 52.0) ** 2 * -4)
    for yy2 in range(y, 73):
        if (abs(x - 52) / 51.0) ** 2 + ((yy2 - 66) / 7.5) ** 2 < 0.84 + 0.16 * rnd.random(): w.putpixel((x, yy2), tuple(int(c) for c in bed[yy2, x][:3]) + (255,))
add('cv_wreck', w.resize((208, 148), 0))

# shells: 16px, two or three tones and an outline, doubled
def shell(kind, base, lo, hi_, line):
    im = Image.new('RGBA', (16, 16)); p = im.load()
    def put(x, y, c):
        if 0 <= x < 16 and 0 <= y < 16: p[x, y] = c + (255,)
    for y in range(16):
        for x in range(16):
            u, v = x - 7.5, y - 7.5
            if kind == 'fan':                 # cockle, scallop
                r = math.hypot(u, v - 0.6); an = math.atan2(u, 7.0 - v)
                if (r < 6.7 and v < 4.6 and abs(an) < 1.15) or (abs(u) < 3.2 and 4 < v < 6.6):
                    put(x, y, lo if math.cos(an * 14) < -0.3 or v > 4.6 else (hi_ if v < -2 and u < 1.5 else base))
            elif kind == 'razor':
                a = (u + v) * 0.707; b = (u - v) * 0.707
                if abs(a) < 2.3 and abs(b) < 8.6: put(x, y, hi_ if a < -0.9 else (lo if int(b + 20) % 4 == 0 else base))
            elif kind == 'cone':              # topshell, wentletrap
                t = (v + 7) / 13.5; wd = 0.7 + t * 5.6
                if 0 <= t <= 1 and abs(u) <= wd: put(x, y, lo if int(v + u * 0.35 + 20) % 3 == 0 else (hi_ if u < -wd * 0.25 else base))
            elif kind == 'tall':
                a = (u - v) * 0.707; b = (u + v) * 0.707; t = (b + 8.5) / 17.0; wd = 0.5 + t * 3.4
                if 0 <= t <= 1 and abs(a) <= wd: put(x, y, lo if int(b + 20) % 3 == 0 else (hi_ if a > 0.4 else base))
            elif kind == 'snail':
                r = math.hypot(u, v * 1.08)
                if r < 6.6: put(x, y, lo if (math.atan2(v, u) + r * 1.15) % math.tau < 1.5 else (hi_ if u + v < -3 else base))
            elif kind == 'oval':              # cowrie
                e = math.hypot(u / 7.0, v / 5.0)
                if e < 1: put(x, y, line if abs(v) < 0.9 and abs(u) < 5.4 and x % 2 == 0 else (hi_ if v < -1.5 and u < 2 else (lo if v > 2 else base)))
            elif kind == 'disc':              # sand dollar
                r = math.hypot(u, v); an = math.atan2(v, u)
                if r < 6.9: put(x, y, lo if 1.5 < r < 5.2 and math.cos(an * 5 + 1.57) > 0.72 else (hi_ if u + v < -4 else base))
    q = im.copy(); s = q.load()
    for y in range(16):
        for x in range(16):
            if p[x, y][3] == 0 and any(0 <= x + a < 16 and 0 <= y + b < 16 and p[x + a, y + b][3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): s[x, y] = line + (255,)
    return q.resize((32, 32), 0)
SH = {'cockle': ('fan', (232, 206, 166), (196, 158, 112), (250, 234, 204), (92, 62, 44)), 'periwinkle': ('snail', (110, 126, 158), (70, 80, 112), (164, 180, 206), (34, 36, 58)),
      'scallop': ('fan', (236, 138, 108), (196, 88, 76), (252, 190, 160), (98, 38, 44)), 'topshell': ('cone', (214, 150, 178), (156, 84, 126), (246, 206, 220), (74, 34, 62)),
      'razorshell': ('razor', (176, 146, 96), (132, 100, 62), (220, 198, 148), (66, 46, 30)), 'cowrie': ('oval', (226, 178, 120), (178, 122, 74), (250, 224, 180), (92, 54, 36)),
      'sanddollar': ('disc', (222, 214, 198), (168, 156, 142), (246, 242, 232), (92, 82, 78)), 'wentletrap': ('tall', (238, 240, 244), (164, 176, 200), (255, 255, 255), (74, 84, 116))}
for k, a in SH.items(): add('cv_' + k, shell(*a))

# rock-pool fish, from the reef pack, brought down to icon size
FISH = {'blenny': 52, 'wrasse': 21, 'boxfish': 53, 'pipefish': 55, 'crescentfin': 25}
for k, i in FISH.items():
    im = Image.open(REEF + '/fish_%d.png' % i).convert('RGBA'); im = im.crop(im.getbbox())
    f = 30.0 / max(im.size)
    a = np.asarray(im.resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.BOX)).copy()
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0); add('f_i_' + k, Image.fromarray(a))

# pack: simple shelves
sheet = Image.new('RGBA', (512, 1024)); x = y = sh = 0; rects = {}
for k, im in sorted(spr.items(), key=lambda t: -t[1].height):
    if x + im.width + 2 > 512: x, y, sh = 0, y + sh + 2, 0
    sheet.paste(im, (x, y)); rects[k] = [x, y, im.width, im.height]; x += im.width + 2; sh = max(sh, im.height)
sheet.crop((0, 0, 512, y + sh)).save(OUT + '/cove.png')
p = OUT + '/atlas.json'; at = json.load(open(p))
for k in [k for k, v in at.items() if v['f'] == 'cove.png']: del at[k]
for k, r in rects.items():
    assert k not in at, k
    at[k] = {'f': 'cove.png', 'r': r}
json.dump(at, open(p, 'w'), separators=(',', ':'))
print(len(rects), 'sprites', sheet.size, y + sh)
