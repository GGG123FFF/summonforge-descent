#!/usr/bin/env python3
"""Bakes Highland Ridge and Sunken Hollow (v1.1): art/ridge_ground.png, art/hollow_ground.png and art/reaches.png
(pines, the beacon, ruins, lamps, icons), and writes the hr_* / sh_* / wk_* / f_i_* rects into art/atlas.json.
  python3 -I tools/bake_reaches.py <ruined temple/Tiled_files> <glacial Layers dir> <Pixel Reef Fish/Content> <project/art>
The land is Craftland's own turf, rock and paving recoloured (snow, slate, drowned moss), so it sits with the rest of
the valley. The temple and statues are Craftpix's ruined temple at 2x. The beacon, lamps and icons are drawn here.
Keep the shapes in step with world_reach.gd."""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
RUIN, GLAC, REEF, OUT = sys.argv[1:5]
rnd = random.Random(110)
lev = Image.open(OUT + '/cl_lev.png').convert('RGBA'); dec = Image.open(OUT + '/cl_decor.png').convert('RGBA'); minev = Image.open(OUT + '/cl_crops.png').convert('RGBA')
mv = Image.open(OUT + '/cl_minev.png').convert('RGBA'); mine = Image.open(OUT + '/cl_mine.png').convert('RGBA')
def cut(im, x, y, w=32, h=32): return im.crop((x, y, x + w, y + h))

def ramp(l, stops):
    xs = [s[0] for s in stops]
    return np.stack([np.interp(l, xs, [s[1][k] for s in stops]) for k in range(3)], -1)
SNOW = [(30, (92, 112, 150)), (70, (150, 172, 206)), (100, (206, 220, 238)), (125, (232, 240, 249)), (170, (250, 252, 255))]
SLATE = [(0, (16, 18, 28)), (45, (44, 48, 62)), (90, (86, 94, 112)), (140, (138, 146, 164)), (200, (196, 204, 218))]
TURF = [(30, (44, 58, 48)), (80, (84, 104, 72)), (120, (112, 132, 84)), (170, (152, 168, 110))]
DROWN = [(30, (16, 34, 34)), (75, (38, 66, 54)), (105, (54, 88, 64)), (130, (72, 108, 72)), (175, (112, 146, 92))]
DSTONE = [(0, (14, 20, 26)), (45, (38, 50, 56)), (90, (76, 94, 94)), (140, (122, 142, 134)), (200, (186, 202, 188))]
def recol(im, green, rock, keep=None):
    a = np.asarray(im).astype('float32').copy(); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    l = 0.3 * r + 0.59 * g + 0.11 * b; gm = (g > r * 1.03) & (g > b)
    out = np.where(gm[..., None], ramp(l, green), ramp(l, rock) if rock else a[..., :3])
    a[..., :3] = out
    return Image.fromarray(a.clip(0, 255).astype('uint8'))

def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2
    g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC)
    return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0
def grain(w, h, seed): return np.repeat(np.repeat(np.random.RandomState(seed).rand(h // 2, w // 2), 2, 0), 2, 1).astype('float32')
def fill(w, h, tiles, seed):
    r = random.Random(seed); im = Image.new('RGBA', (w, h))
    for y in range(0, h, 32):
        for x in range(0, w, 32): im.paste(r.choice(tiles), (x, y))
    return np.asarray(im).copy()
def seg_d(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay; t = np.clip(((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy), 0, 1)
    return np.hypot(px - ax - vx * t, py - ay - vy * t)
def up(m, n):  o = np.zeros_like(m); o[:-n] = m[n:]; return o      # shifted up
def dn(m, n):  o = np.zeros_like(m); o[n:] = m[:-n]; return o      # shifted down
def paint(g, m, c, k=1.0): g[m, :3] = (g[m, :3] * (1 - k) + np.array(c) * k).astype('uint8')

grass = [cut(lev, x, y) for x in (64, 96) for y in (64, 96)]
speck = [cut(lev, 1216 + 32 * i, 896 + 32 * j) for i in range(10) for j in range(8)]
dgrass = [cut(lev, 320 + x, 64 + y) for x in (0, 32) for y in (0, 32)]
dirt = [cut(lev, 1824 + 32 * i, 928 + 32 * j) for i in range(2) for j in range(5)]
wat = [cut(lev, 0 + 128 * i + 32 * a, 1888 + 32 * b) for i in range(4) for a in (1, 2) for b in (0, 1)]
pave = [cut(lev, 1600 + 32 * i, 320 + 32 * j) for i in range(3) for j in range(3)]

# ================================================================ Highland Ridge
W, H = 3072, 1152
LIP, FOOT, TOP = 560, 720, 236                 # the cliff between the two terraces, and the top terrace's far edge
STAIRS = (620, 2380); TARN = (1530, 846, 210, 84); FALL = (1466, 1594)      # x of the river's banks
snow = fill(W, H, [recol(t, SNOW, SLATE) for t in grass], 1)
turf = fill(W, H, [recol(t, TURF, SLATE) for t in grass * 5 + speck[40:]], 2)
yy, xx = np.mgrid[0:H, 0:W].astype('float32')
n = noise(W, H, 96, 5) * 0.62 + noise(W, H, 28, 6) * 0.26 + grain(W, H, 7) * 0.12
alt = np.where(yy < LIP + 40, 0.86, np.interp(yy, [FOOT, 860, H], [0.66, 0.44, 0.30]))
m = n < alt
g = turf.copy(); g[m] = snow[m]
e = m & ~up(m, 4); paint(g, e, (168, 190, 222), 0.85)              # the shaded foot of each drift
e = ~m & dn(m, 4); paint(g, e, (40, 52, 60), 0.35)                 # and its shadow on the turf
# trodden path
P1 = [(0, 980), (300, 965), (620, 900), (900, 975), (1530, 1000), (2050, 960), (2380, 900), (2760, 950)]
P2 = [(620, 500), (900, 440), (1340, 424), (1720, 424), (2080, 452), (2380, 500), (2700, 440), (2930, 432)]
d = np.full((H, W), 1e9, 'float32')
for pl in (P1, P2, [(620, 700), (620, 900)], [(2380, 700), (2380, 900)], [(620, 580), (620, 500)], [(2380, 580), (2380, 500)], [(400, 470), (620, 500)]):
    for a, b in zip(pl, pl[1:]): d = np.minimum(d, seg_d(xx, yy, *a, *b))
pw = 26 + noise(W, H, 40, 8) * 16 + grain(W, H, 9) * 6 - 11
dr = np.asarray(Image.fromarray(fill(W, H, dirt, 3))).astype('float32'); dl = dr[..., 0] * .3 + dr[..., 1] * .59 + dr[..., 2] * .11
drc = ramp(dl, [(40, (70, 66, 70)), (110, (138, 130, 126)), (170, (184, 176, 168))]).astype('uint8')
pm = d < pw; g[pm, :3] = drc[pm]
e = pm & ~dn(pm, 3); paint(g, e, (74, 78, 92), 0.6)
def water(g, m, W, H, seed, hi, lo, foam):
    w = fill(W, H, wat, seed).astype('float32'); l = w[..., 0] * .3 + w[..., 1] * .59 + w[..., 2] * .11
    c = ramp(l, [(50, lo), (85, hi), (120, foam)]).astype('uint8'); g[m, :3] = c[m]
    e = m & ~dn(m, 10); paint(g, e, lo, 0.75)                      # the bank's shadow on the water
    e = m & ~dn(m, 3); paint(g, e, (20, 26, 40), 0.9)
    for k in (up(m, 3), np.roll(m, 3, 1), np.roll(m, -3, 1)): paint(g, m & ~k, foam, 0.75)
wob = noise(W, H, 48, 11) * 16 - 8 + noise(W, H, 14, 12) * 6
river = (np.abs(xx - 1530) < 56 + wob * 0.7) & (yy > TOP + 70) & (yy < LIP + 6)
river |= ((xx - 1530) / 120.0) ** 2 + ((yy - 330) / 44.0) ** 2 < 1 + wob / 60
tarn = ((xx - TARN[0]) / TARN[2]) ** 2 + ((yy - TARN[1]) / TARN[3]) ** 2 < 1 + wob / 110
tarn |= (np.abs(xx - 1530) < 60) & (yy > FOOT - 4) & (yy < TARN[1])
im = Image.fromarray(g)
# the cliff between the terraces: turf lip and rock out of Craftland's block, in snow and slate
blk = recol(cut(lev, 0, 0, 192, 288), SNOW, SLATE); cliff = Image.new('RGBA', (W, 32 + FOOT - LIP))
for x in range(0, W, 32):
    c = 32 * rnd.randrange(1, 5)
    cliff.paste(cut(blk, c, 160), (x, 0)); cliff.paste(cut(blk, c, 192), (x, 32))
    for k in range(3): cliff.paste(cut(blk, 32 * (1 + (x // 32) % 4), 224), (x, 64 + 32 * k))
    cliff.paste(cut(blk, 32 * (1 + (x // 32) % 4), 256), (x, 160))
im.paste(cliff, (0, LIP - 32), cliff)
sh = Image.new('RGBA', (W, 40)); q = ImageDraw.Draw(sh)
for i in range(20): q.rectangle([0, i * 2, W, i * 2 + 1], fill=(28, 34, 58, int(120 * (1 - i / 20.0))))
im.alpha_composite(sh, (0, FOOT - 2))
st = recol(cut(lev, 640, 1008, 128, 110), SNOW, [(0, (24, 26, 36)), (60, (70, 74, 88)), (120, (142, 146, 158)), (170, (202, 206, 214))])
for sx in STAIRS:
    im.paste(st.crop((0, 0, 128, 88)), (sx - 64, LIP - 8)); im.paste(st.crop((0, 22, 128, 110)), (sx - 64, LIP + 80))
    for ex in (sx - 70, sx + 62):
        ImageDraw.Draw(im).rectangle([ex, LIP - 12, ex + 7, FOOT + 6], fill=(60, 64, 80, 255)); ImageDraw.Draw(im).rectangle([ex + 1, LIP - 12, ex + 3, FOOT + 6], fill=(150, 158, 176, 255))
g = np.asarray(im).copy()
water(g, river | tarn, W, H, 4, (92, 152, 184), (48, 92, 132), (206, 232, 244))
# far peaks past the edge of the top terrace
lay = lambda n_: Image.open(GLAC + '/' + n_).convert('RGBA')
bg = lay('sky_lightened.png'); s_ = 2 if bg.width < 700 else 1; bw, bh = bg.width * s_, bg.height * s_
sky = Image.new('RGBA', (W, TOP + 40)); one = Image.new('RGBA', (bw, bh))
for nm in ('sky_lightened.png', 'clouds_bg.png', 'glacial_mountains.png'):
    one.alpha_composite(lay(nm).resize((bw, bh), 0))
top = max(0, int(bh * 0.40) - 96)
for x in range(0, W, bw): sky.paste(one.crop((0, top, bw, min(bh, top + TOP + 40))), (x, 0))
k_ = noise(W, 8, 60, 21)[0] * 26 + noise(W, 8, 18, 22)[0] * 12
edge = (TOP - 20 + k_ // 2 * 2)[None, :]; sm = yy[:TOP + 40] < edge
sk = np.asarray(sky); g[:TOP + 40][sm] = sk[sm]
full = np.zeros((H, W), bool); full[:TOP + 40] = sm
paint(g, ~full & dn(full, 6) & (yy < TOP + 60), (255, 255, 255), 0.9)
e = full & ~up(full, 4); e[TOP + 38:] = False; paint(g, e, (120, 140, 176), 0.8)
Image.fromarray(g).convert('RGB').quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/ridge_ground.png')

# ================================================================ Sunken Hollow
W, H = 2112, 1408
yy, xx = np.mgrid[0:H, 0:W].astype('float32')
LAND = [('e', 210, 1130, 230, 180), ('c', 360, 1080, 800, 850, 42), ('r', 780, 560, 1332, 900), ('r', 820, 330, 1292, 580), ('c', 1310, 760, 1660, 900, 38),
        ('e', 1790, 960, 220, 160), ('e', 1660, 420, 190, 130), ('c', 1690, 500, 1760, 860, 36), ('e', 400, 480, 210, 140), ('e', 1056, 1180, 210, 120), ('c', 1056, 880, 1056, 1100, 38)]
def land(W, H, off):
    m = np.zeros((H, W), bool)
    for s in LAND:
        if s[0] == 'e': m |= ((xx - s[1]) / (s[3] + off)) ** 2 + ((yy - s[2]) / (s[4] + off)) ** 2 < 1
        elif s[0] == 'r': m |= (xx > s[1] - off) & (xx < s[3] + off) & (yy > s[2] - off) & (yy < s[4] + off)
        else: m |= seg_d(xx, yy, s[1], s[2], s[3], s[4]) < s[5] + off
    return m
wob = noise(W, H, 72, 31) * 44 - 18 + noise(W, H, 18, 32) * 12
dspeck = [cut(lev, 1216 + 32 * i, 1184 + 32 * j) for i in range(8) for j in range(6)]
moss = fill(W, H, [recol(t, DROWN, DSTONE) for t in dgrass * 9 + dspeck], 33)
g = moss.copy()
lm = land(W, H, 6 + wob * 0.6)
border = np.minimum.reduce([yy - 200, W - xx - 70 + noise(W, H, 64, 35) * 40 - 20, H - yy - 70 + noise(W, H, 64, 36) * 40 - 20, xx - 60 + noise(W, H, 64, 37) * 40 - 20]) < 0
# paving: the court, the terrace and the causeways, with moss coming through
pv = fill(W, H, [recol(t, DROWN, DSTONE) for t in pave], 34)
for y in range(0, H, 96):
    for x in range(0, W, 96): pv[y:y + 96, x:x + 96] = np.asarray(recol(cut(lev, 1600, 320, 96, 96), DROWN, DSTONE))[:min(96, H - y), :min(96, W - x)]
pd = np.full((H, W), 1e9, 'float32')
for s in LAND:
    if s[0] == 'c': pd = np.minimum(pd, seg_d(xx, yy, s[1], s[2], s[3], s[4]) - 26)
    if s[0] == 'r': pd = np.minimum(pd, np.maximum(np.maximum(s[1] - xx, xx - s[3]), np.maximum(s[2] - yy, yy - s[4])) + 8)
pm = pd + noise(W, H, 34, 38) * 26 - 12 + grain(W, H, 39) * 5 < 0
g[pm] = pv[pm]; paint(g, pm & ~dn(pm, 3), (22, 36, 38), 0.5); paint(g, ~pm & dn(pm, 4), (14, 28, 30), 0.4)
# the mosaic: four quarters, a lamp in the middle
cx, cy = 1056, 730; u, v = (xx - cx) // 4 * 4, (yy - cy) / 0.72 // 4 * 4; r = np.hypot(u, v); an = np.degrees(np.arctan2(v, u)) % 360
Q = [(196, 92, 58), (66, 124, 176), (150, 190, 170), (150, 118, 72)]; gr = 0.78 + 0.32 * grain(W, H, 40)
def mos(mask, c):
    mask = mask & (noise(W, H, 40, 41) < 0.78); g[mask, :3] = (np.array(c)[None] * gr[mask][:, None]).clip(0, 255).astype('uint8')
for i in range(4):
    q = np.abs((an - (i * 90 + 270) + 180) % 360 - 180) <= 45
    mos((r > 92) & (r < 128) & q, Q[i])
mos((r >= 128) & (r < 136), (196, 190, 160)); mos((r > 84) & (r <= 92), (196, 190, 160)); mos(r <= 84, (44, 66, 74))
mos((r < 60) & (np.abs(((an % 45) - 22.5)) > 15), (214, 186, 104)); mos(r < 34, (236, 214, 140)); mos(r < 14, (250, 240, 200))
wm = ~lm & ~border
water(g, wm, W, H, 42, (38, 104, 108), (18, 58, 70), (126, 186, 172))
# drowned paving showing under the shallows
u2 = (noise(W, H, 90, 43) > 0.6) & wm & ~dn(~wm, 14); k = 0.16; g[u2, :3] = (g[u2, :3] * (1 - k) + pv[u2, :3] * k).astype('uint8')
im = Image.fromarray(g)
# the wall of the hollow
blk = recol(cut(lev, 256, 0, 192, 288), DROWN, DSTONE)
for x in range(0, W, 32):
    c = 32 * rnd.randrange(1, 5)
    for k in range(2): im.paste(cut(blk, c, 64 + 32 * rnd.randrange(2)), (x, 32 * k))
    a = cut(blk, c, 160); im.paste(a, (x, 64)); im.paste(cut(blk, c, 192), (x, 96), cut(blk, c, 192)); im.paste(cut(blk, 32 * (1 + (x // 32) % 4), 224), (x, 128)); im.paste(cut(blk, 32 * (1 + (x // 32) % 4), 256), (x, 160), cut(blk, 32 * (1 + (x // 32) % 4), 256))
sh = Image.new('RGBA', (W, 56)); q = ImageDraw.Draw(sh)
for i in range(28): q.rectangle([0, i * 2, W, i * 2 + 1], fill=(6, 16, 22, int(150 * (1 - i / 28.0))))
im.alpha_composite(sh, (0, 186))
# old trees shoulder in round the other three sides, back rows first
ruin = Image.open(RUIN + '/Exterior_objects.png').convert('RGBA'); x2 = lambda i, k=2: i.resize((i.width * k, i.height * k), 0)
def drown(i, k=0.72):
    a = np.asarray(i).astype('float32').copy(); a[..., :3] *= np.array([0.62, 0.86, 0.84]) * (k / 0.72) ; return Image.fromarray(a.clip(0, 255).astype('uint8'))
tint_ = lambda i: recol(i, [(20, (8, 22, 24)), (70, (18, 48, 44)), (120, (36, 80, 62)), (200, (76, 124, 80))], [(0, (8, 12, 18)), (90, (44, 48, 46)), (200, (90, 96, 88))])
oaks = [cut(lev, 652, 1294, 200, 230), cut(lev, 870, 1326, 146, 190)]; oaks = [tint_(o.crop(o.getbbox())) for o in oaks]
spots = []
for y in range(250, H + 160, 92): spots += [(rnd.randrange(-40, 40), y + rnd.randrange(-20, 20)), (W + rnd.randrange(-40, 40), y + rnd.randrange(-20, 20))]
for x in range(20, W, 118): spots += [(x + rnd.randrange(-24, 24), H + 30 + rnd.randrange(-14, 14)), (x + 60, H + 110)]
for x, y in sorted(spots, key=lambda t: t[1]):
    o = rnd.choice(oaks); im.alpha_composite(o, (max(0, x - o.width // 2), max(0, y - o.height)), (max(0, o.width // 2 - x), 0)) if y - o.height < H else None
im.convert('RGB').quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/hollow_ground.png')

# ================================================================ sprites
spr = {}
def add(k, im): spr[k] = im.crop(im.getbbox())
def frost(im, amt=0.62):         # snow lying on whatever faces up
    a = np.asarray(im).astype('float32').copy(); l = a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11; al = a[..., 3] > 0
    gm = al & (a[..., 1] > a[..., 0] * 1.03) & (a[..., 1] > a[..., 2]); hi = np.percentile(l[gm], 100 * (1 - amt)) if gm.any() else 999
    s = gm & (l > hi); out = a.copy(); cold = gm & ~s
    out[cold, :3] = a[cold, :3] * np.array([0.66, 0.78, 0.92]); out[s, :3] = ramp(np.interp(l[s], [hi, l[gm].max()], [70, 160]), SNOW)
    return Image.fromarray(out.clip(0, 255).astype('uint8'))
add('hr_pine0', frost(cut(dec, 0, 0, 84, 146))); add('hr_pine1', frost(cut(dec, 85, 0, 72, 124)))
rk = Image.fromarray(np.asarray(recol(cut(dec, 194, 0, 58, 52), SNOW, SLATE))); add('hr_rock', rk); add('sh_rock', recol(cut(dec, 194, 0, 58, 52), DROWN, DSTONE))
bush = [cut(lev, 726, 1312, 64, 62)]
add('hr_bush', frost(cut(lev, 580, 1312, 60, 62), 0.5)); add('sh_bush', drown(cut(lev, 580, 1312, 60, 62), 0.8))
add('hr_bridge', recol(cut(lev, 966, 1102, 244, 178), SNOW, [(0, (20, 20, 30)), (60, (74, 72, 84)), (110, (122, 122, 136)), (190, (206, 212, 224))]))
fl = np.asarray(cut(lev, 512, 1830, 192, 64)).astype('float32').copy(); l = fl[..., 0] * .3 + fl[..., 1] * .59 + fl[..., 2] * .11
fl[..., :3] = ramp(l, [(90, (74, 130, 172)), (150, (146, 200, 226)), (200, (236, 248, 253))]); k = np.linspace(0, 1, 20)[:, None, None]; body = fl[4:60].copy(); body[-20:, :, :3] = body[-20:, :, :3] * (1 - k) + body[:20, :, :3] * k; body = body[20:]      # the end runs into the start
fl = np.asarray(Image.fromarray(np.concatenate([body, body])[:72].clip(0, 255).astype('uint8'))).astype('float32'); spr['hr_fall'] = Image.fromarray(fl.astype('uint8'))
add('hr_foam', cut(lev, 512, 1894, 192, 30))
sil = np.asarray(cut(mv, 165, 320, 54, 60)).astype('float32').copy(); l = sil[..., 0] * .3 + sil[..., 1] * .59 + sil[..., 2] * .11; cr = sil[..., 2] > sil[..., 0] * 1.04
sil[..., :3] = np.where(cr[..., None], ramp(l, [(30, (52, 66, 116)), (90, (150, 172, 222)), (150, (232, 242, 255)), (200, (255, 255, 255))]), ramp(l, SLATE)); add('hr_vein', Image.fromarray(sil.clip(0, 255).astype('uint8')))
def tint(im, f): a = np.asarray(im).astype('float32').copy(); a[..., :3] = a[..., :3] * np.array(f); return Image.fromarray(a.clip(0, 255).astype('uint8'))
add('sh_vein', tint(cut(mv, 165, 256, 54, 60), (0.8, 1.05, 0.95)))
add('hr_ladder', tint(cut(mine, 1920, 308, 32, 156), (0.86, 0.9, 1.02)))
# the ruins
tm = cut(ruin, 0, 0, 170, 140); tm.paste((0, 0, 0, 0), (143, 0, 170, 60)); add('sh_temple', x2(tint(tm, (0.80, 0.94, 0.92))))
for i in range(3): add('sh_stat%d' % i, x2(tint(cut(ruin, 6 + 64 * i, 472, 52, 96), (0.78, 0.92, 0.90))))
for i, bx in enumerate(((228, 335, 26, 34), (260, 340, 26, 28), (292, 344, 28, 24), (228, 386, 26, 36), (254, 392, 26, 30))): add('sh_pil%d' % i, x2(tint(cut(ruin, *bx), (0.78, 0.92, 0.90))))

O = (26, 26, 38, 255)
def half(w, h): im = Image.new('RGBA', (w, h)); return im, ImageDraw.Draw(im)
S = [(58, 62, 80, 255), (92, 98, 118, 255), (130, 138, 158, 255), (176, 184, 200, 255), (240, 246, 252, 255)]
# the High Beacon: a drum tower with a stair cut round it and an iron basket on top
im, q = half(64, 124)
q.ellipse([4, 104, 60, 123], fill=S[1], outline=O); q.rectangle([10, 32, 54, 113], fill=S[2])
for y in range(32, 114):
    for x in range(10, 55):
        t = (x - 10) / 44.0; row = (y - 32) // 6; bx = (x + (row % 2) * 5) % 10
        c = S[2] if t < 0.55 else S[1]
        if t < 0.18: c = S[3]
        if t > 0.84: c = S[0]
        if (y - 32) % 6 == 5 or bx == 9: c = S[0] if t > 0.5 else S[1]
        elif rnd.random() < 0.05: c = S[3]
        im.putpixel((x, y), c)
q.line([(9, 32), (9, 112)], fill=O); q.line([(55, 32), (55, 112)], fill=O); q.arc([9, 104, 55, 121], 0, 180, fill=O)
for i in range(9): q.rectangle([12 + i * 5, 104 - i * 7, 18 + i * 5, 107 - i * 7], fill=S[3], outline=S[0])          # the cut stair
q.rectangle([27, 88, 37, 110], fill=(30, 26, 34, 255), outline=O); q.rectangle([26, 86, 38, 88], fill=S[3])
q.rectangle([5, 25, 59, 33], fill=S[2], outline=O); q.line([(6, 26), (58, 26)], fill=S[4]); q.line([(6, 27), (58, 27)], fill=S[4])
for x in (6, 19, 32, 45, 53): q.rectangle([x, 18, x + 6, 26], fill=S[2], outline=O); q.line([(x + 1, 18), (x + 5, 18)], fill=S[4]); q.line([(x + 1, 19), (x + 5, 19)], fill=S[4])
q.polygon([(20, 4), (44, 4), (40, 18), (24, 18)], fill=(44, 40, 48, 255), outline=O)
for x in (24, 29, 35, 40): q.line([(x, 4), (x if x > 26 and x < 38 else (26 if x < 30 else 38), 17)], fill=(112, 104, 112, 255))
q.line([(19, 4), (45, 4)], fill=(140, 132, 140, 255)); add('hr_beacon', x2(im))
# the goods line: a gantry, a wheel and a basket
W_ = [(52, 34, 24, 255), (94, 62, 40, 255), (134, 92, 58, 255), (176, 130, 84, 255)]
im, q = half(56, 62)
for x in (6, 44): q.rectangle([x, 10, x + 6, 60], fill=W_[1], outline=O); q.line([(x + 1, 11), (x + 1, 59)], fill=W_[3])
q.polygon([(6, 56), (0, 61), (14, 61)], fill=W_[1], outline=O); q.polygon([(49, 56), (42, 61), (55, 61)], fill=W_[1], outline=O)
q.rectangle([2, 6, 54, 12], fill=W_[2], outline=O); q.line([(3, 7), (53, 7)], fill=(240, 246, 252, 255)); q.line([(12, 13), (20, 21)], fill=W_[1], width=2); q.line([(44, 13), (36, 21)], fill=W_[1], width=2)
q.ellipse([20, 1, 36, 17], outline=O, width=1); q.ellipse([21, 2, 35, 16], outline=(150, 150, 164, 255), width=2); q.line([(28, 3), (28, 15)], fill=(110, 110, 124, 255)); q.line([(22, 9), (34, 9)], fill=(110, 110, 124, 255)); add('hr_gantry', x2(im))
im, q = half(30, 26); q.line([(15, 0), (3, 12)], fill=(90, 80, 70, 255)); q.line([(15, 0), (27, 12)], fill=(90, 80, 70, 255)); q.polygon([(1, 11), (29, 11), (26, 25), (4, 25)], fill=W_[2], outline=O)
for y in range(13, 25, 3): q.line([(3, y), (27, y)], fill=W_[1])
for x in range(5, 27, 4): q.line([(x, 12), (x, 24)], fill=W_[3])
q.line([(1, 11), (29, 11)], fill=W_[3]); add('hr_basket', x2(im))
im, q = half(34, 16); q.arc([-6, 2, 12, 15], 90, 180, fill=O); q.line([(3, 14), (32, 14)], fill=(150, 150, 164, 255)); q.line([(3, 15), (32, 15)], fill=O)
for x in (8, 18, 28): q.line([(x, 9), (x, 14)], fill=W_[0])
for y, c in ((6, W_[3]), (7, W_[2]), (8, W_[1])): q.line([(3, y), (32, y)], fill=c)
q.rectangle([2, 5, 33, 9], outline=O); q.line([(2, 6), (0, 11)], fill=O); add('hr_sledge', x2(im))
# things the valley works and the villagers' later stories put up (world_works.gd)
BR = [(92, 60, 24, 255), (150, 104, 40, 255), (204, 156, 64, 255), (250, 222, 140, 255)]
def planks(q, x0, y0, x1, y1, n=4):
    q.rectangle([x0, y0, x1, y1], fill=W_[2], outline=O)
    for i in range(1, n): yy_ = y0 + (y1 - y0) * i // n; q.line([(x0 + 1, yy_), (x1 - 1, yy_)], fill=W_[1])
    q.line([(x0 + 1, y0 + 1), (x1 - 1, y0 + 1)], fill=W_[3])
im, q = half(40, 46)                                                       # the Marrow Lass's bell, on a frame of her own ribs
q.line([(6, 45), (12, 4)], fill=O, width=5); q.line([(34, 45), (28, 4)], fill=O, width=5); q.line([(6, 44), (12, 5)], fill=W_[2], width=3); q.line([(34, 44), (28, 5)], fill=W_[1], width=3)
q.rectangle([8, 3, 32, 8], fill=W_[2], outline=O); q.line([(9, 4), (31, 4)], fill=W_[3])
q.polygon([(16, 10), (24, 10), (27, 24), (30, 28), (10, 28), (13, 24)], fill=BR[1], outline=O); q.line([(16, 12), (14, 25)], fill=BR[3]); q.line([(17, 12), (15, 25)], fill=BR[2]); q.line([(11, 27), (29, 27)], fill=BR[2]); q.rectangle([19, 28, 21, 31], fill=BR[0], outline=O); q.line([(20, 32), (20, 40)], fill=(190, 176, 140, 255))
add('wk_bell', x2(im))
im, q = half(120, 34)                                                      # the Long Table, laid
for x in (8, 58, 106): q.rectangle([x, 18, x + 5, 32], fill=W_[0], outline=O)
q.rectangle([1, 6, 118, 21], fill=W_[2], outline=O)
for y in (10, 14): q.line([(2, y), (117, y)], fill=W_[1])
q.rectangle([2, 18, 117, 20], fill=W_[1]); q.line([(2, 7), (117, 7)], fill=W_[3])
q.rectangle([1, 9, 118, 15], fill=(196, 74, 62, 255)); q.line([(1, 9), (118, 9)], fill=(226, 120, 100, 255)); q.line([(1, 15), (118, 15)], fill=(136, 42, 44, 255))
for i, x in enumerate(range(8, 114, 13)):
    if i % 4 == 0: q.rectangle([x, 3, x + 5, 11], fill=(60, 52, 56, 255), outline=O); q.rectangle([x + 1, 5, x + 4, 9], fill=(255, 214, 120, 255)); q.point((x + 2, 6), fill=(255, 250, 220, 255))
    elif i % 4 == 1: q.ellipse([x - 1, 6, x + 8, 12], fill=(232, 226, 210, 255), outline=O); q.ellipse([x + 1, 5, x + 6, 9], fill=(206, 146, 72, 255))
    elif i % 4 == 2: q.ellipse([x, 4, x + 7, 11], fill=(222, 120, 44, 255), outline=O); q.line([(x + 3, 3), (x + 4, 5)], fill=(76, 122, 60, 255)); q.line([(x + 2, 6), (x + 2, 9)], fill=(248, 172, 92, 255))
    else: q.rectangle([x, 5, x + 3, 11], fill=(92, 130, 104, 255), outline=O); q.ellipse([x + 4, 8, x + 9, 12], fill=(232, 226, 210, 255), outline=O)
add('wk_table', x2(im))
im, q = half(120, 14); 
for x in (8, 106): q.rectangle([x, 6, x + 4, 13], fill=W_[0], outline=O)
planks(q, 1, 2, 118, 8, 2); add('wk_form', x2(im))
im, q = half(44, 42)                                                       # the works board: plans pinned up under a little roof
for x in (5, 35): q.rectangle([x, 8, x + 3, 41], fill=W_[1], outline=O)
q.rectangle([3, 11, 40, 31], fill=(120, 84, 52, 255), outline=O); q.polygon([(0, 11), (22, 1), (43, 11)], fill=(64, 104, 96, 255), outline=O); q.line([(3, 10), (22, 2)], fill=(116, 166, 148, 255))
q.rectangle([6, 14, 20, 28], fill=(74, 108, 150, 255), outline=(30, 44, 72, 255)); q.line([(8, 25), (13, 18), (18, 25)], fill=(206, 226, 246, 255)); q.line([(8, 25), (18, 25)], fill=(206, 226, 246, 255)); q.line([(13, 18), (13, 25)], fill=(150, 184, 220, 255))
q.rectangle([23, 14, 30, 21], fill=(236, 226, 198, 255), outline=(120, 100, 70, 255)); q.rectangle([32, 15, 38, 25], fill=(236, 226, 198, 255), outline=(120, 100, 70, 255)); q.rectangle([24, 23, 30, 29], fill=(214, 190, 140, 255), outline=(120, 100, 70, 255))
for x, y in ((13, 14), (26, 15), (35, 16), (27, 24)): q.point((x, y), fill=(214, 70, 60, 255))
add('wk_board', x2(im))
im, q = half(12, 30); q.rectangle([4, 4, 6, 29], fill=W_[1], outline=O); q.line([(5, 5), (5, 28)], fill=W_[3]); q.line([(6, 5), (10, 5), (10, 8)], fill=BR[1]); add('wk_hook', x2(im))
im2 = im.copy(); q = ImageDraw.Draw(im2); q.rectangle([7, 9, 11, 16], fill=(54, 48, 54, 255), outline=O); q.rectangle([8, 10, 10, 14], fill=(255, 216, 124, 255)); q.point((9, 11), fill=(255, 252, 226, 255)); add('wk_hooklit', x2(im2))
im, q = half(40, 44)                                                       # Pip's stone, with everybody on it
q.polygon([(3, 43), (3, 14), (9, 5), (20, 1), (31, 5), (36, 14), (36, 43)], fill=S[2], outline=O); q.line([(5, 40), (5, 15), (10, 7), (20, 3)], fill=S[3]); q.line([(34, 42), (34, 15)], fill=S[1]); q.rectangle([1, 39, 38, 43], fill=S[1], outline=O); q.line([(2, 40), (37, 40)], fill=S[3])
for y in range(12, 37, 3):
    x = 9
    while x < 30: w_ = rnd.randrange(3, 8); q.line([(x, y), (min(31, x + w_), y)], fill=S[0]); x += w_ + 3
add('wk_names', x2(im))
# lamp stone, lit from the game
D_ = [(34, 46, 52, 255), (66, 84, 86, 255), (104, 124, 118, 255), (156, 174, 160, 255)]
im, q = half(22, 40)
q.polygon([(3, 39), (18, 39), (16, 33), (5, 33)], fill=D_[1], outline=O); q.rectangle([7, 15, 14, 33], fill=D_[1], outline=O); q.line([(8, 16), (8, 32)], fill=D_[3]); q.line([(9, 16), (9, 32)], fill=D_[2])
q.polygon([(1, 8), (20, 8), (16, 16), (5, 16)], fill=D_[2], outline=O); q.line([(2, 8), (19, 8)], fill=D_[3]); q.ellipse([3, 5, 18, 11], fill=(20, 26, 30, 255), outline=O); q.rectangle([10, 22, 12, 27], fill=D_[0])
for x, y in ((6, 34), (15, 34), (8, 30), (13, 18)): im.putpixel((x, y), (88, 128, 74, 255))
add('sh_lamp', x2(im))
im, q = half(14, 8); q.ellipse([0, 0, 13, 7], fill=(52, 112, 74, 255), outline=(20, 48, 44, 255)); q.polygon([(7, 4), (13, 0), (13, 4)], fill=(0, 0, 0, 0)); q.line([(3, 3), (6, 3)], fill=(104, 160, 98, 255)); add('sh_pad', x2(im))
im, q = half(40, 14)                                                       # the jetty's boards
q.rectangle([0, 0, 39, 13], fill=W_[1], outline=O)
for x in range(3, 40, 6): q.line([(x, 1), (x, 12)], fill=W_[0])
q.line([(1, 1), (38, 1)], fill=W_[3]); add('sh_boards', x2(tint(im, (0.8, 0.9, 0.95))))

im, q = half(26, 14); q.ellipse([0, 3, 25, 13], fill=D_[0], outline=O); q.ellipse([0, 0, 25, 10], fill=D_[1], outline=O); q.ellipse([3, 1, 21, 7], fill=D_[2]); q.line([(7, 2), (15, 2)], fill=D_[3]); q.line([(16, 5), (20, 8)], fill=D_[0]); add('sh_step', x2(im))
# icons: 16px, outlined, doubled
def icon(f, line=O):
    im = Image.new('RGBA', (16, 16)); f(ImageDraw.Draw(im), im); s = im.copy(); p = im.load(); o = s.load()
    for y in range(16):
        for x in range(16):
            if p[x, y][3] == 0 and any(0 <= x + a < 16 and 0 <= y + b < 16 and p[x + a, y + b][3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): o[x, y] = line
    return x2(s)
def f_snowbell(q, im):
    q.line([(8, 14), (8, 6), (5, 3)], fill=(84, 134, 96)); q.polygon([(11, 14), (13, 9), (9, 13)], fill=(104, 158, 110)); q.polygon([(2, 9), (3, 5), (6, 4), (8, 9)], fill=(236, 242, 252)); q.line([(2, 9), (8, 9)], fill=(150, 176, 222)); q.point((5, 10), fill=(240, 206, 96))
def f_cloud(q, im):
    for x, y in ((5, 8), (9, 7), (7, 11), (11, 11), (4, 11), (8, 9)): q.ellipse([x - 2, y - 2, x + 1, y + 1], fill=(240, 164, 62)); q.point((x - 1, y - 1), fill=(255, 220, 140))
    q.line([(7, 5), (9, 1)], fill=(92, 134, 74)); q.polygon([(9, 3), (13, 2), (11, 5)], fill=(110, 156, 84))
def f_moss(q, im):
    q.ellipse([2, 6, 13, 13], fill=(116, 156, 150)); q.ellipse([4, 4, 11, 10], fill=(160, 198, 188))
    for x, y in ((5, 6), (8, 5), (10, 8), (4, 10), (7, 10), (11, 11)): q.point((x, y), fill=(232, 244, 246))
def f_feather(q, im):
    q.line([(3, 14), (13, 2)], fill=(238, 240, 248), width=1); q.polygon([(4, 12), (4, 6), (12, 1), (14, 3), (9, 10)], fill=(168, 182, 210)); q.line([(4, 13), (13, 2)], fill=(244, 248, 252)); q.line([(6, 9), (5, 7)], fill=(104, 116, 150)); q.line([(8, 7), (7, 4)], fill=(104, 116, 150)); q.line([(8, 9), (11, 8)], fill=(104, 116, 150))
def f_skysilver(q, im):
    q.polygon([(2, 10), (5, 4), (10, 2), (14, 7), (12, 13), (5, 14)], fill=(152, 170, 206)); q.polygon([(5, 4), (10, 2), (9, 7), (5, 8)], fill=(238, 246, 255)); q.polygon([(9, 7), (14, 7), (12, 13), (8, 12)], fill=(108, 124, 168)); q.point((11, 4), fill=(255, 255, 255)); q.line([(4, 11), (7, 13)], fill=(196, 212, 238))
def f_lampglass(q, im):
    q.polygon([(4, 13), (3, 6), (7, 1), (9, 9)], fill=(92, 200, 176)); q.polygon([(9, 13), (8, 6), (12, 3), (13, 11)], fill=(56, 150, 150)); q.line([(5, 11), (5, 6), (7, 3)], fill=(222, 255, 240)); q.line([(10, 11), (11, 6)], fill=(150, 236, 214))
def f_lily(q, im):
    q.ellipse([1, 9, 14, 14], fill=(54, 116, 78))
    for a in (-60, -30, 0, 30, 60): r_ = math.radians(a); q.polygon([(6, 10), (9, 10), (7.5 + 8 * math.sin(r_), 10 - 8 * math.cos(r_))], fill=(206, 214, 250) if a % 60 else (238, 240, 255))
    q.rectangle([7, 8, 8, 9], fill=(250, 214, 110))
def f_cress(q, im):
    for x, y in ((4, 9), (8, 6), (11, 9), (6, 12), (10, 12)): q.line([(8, 14), (x, y)], fill=(58, 104, 66)); q.ellipse([x - 2, y - 2, x + 1, y + 1], fill=(92, 164, 90)); q.point((x - 1, y - 1), fill=(168, 220, 132))
def f_glowcap(q, im):
    q.rectangle([7, 8, 8, 13], fill=(206, 224, 214)); q.pieslice([2, 2, 13, 14], 180, 360, fill=(72, 176, 190)); q.line([(4, 5), (6, 4)], fill=(206, 255, 250)); q.point((9, 5), fill=(206, 255, 250)); q.point((11, 7), fill=(160, 240, 236)); q.rectangle([3, 13, 4, 14], fill=(206, 224, 214)); q.pieslice([1, 9, 6, 14], 180, 360, fill=(56, 148, 170))
def f_votive(q, im):
    q.ellipse([3, 3, 12, 12], fill=(116, 128, 104)); q.ellipse([4, 4, 11, 11], fill=(158, 168, 128)); q.rectangle([7, 5, 8, 10], fill=(84, 96, 80)); q.rectangle([6, 5, 9, 6], fill=(84, 96, 80)); q.point((5, 5), fill=(214, 220, 180))
for k, f in {'hr_snowbell': f_snowbell, 'hr_cloudberry': f_cloud, 'hr_frostmoss': f_moss, 'hr_feather': f_feather, 'hr_skysilver': f_skysilver, 'sh_lampglass': f_lampglass, 'sh_moonlily': f_lily, 'sh_cress': f_cress, 'sh_glowcap': f_glowcap, 'sh_votive': f_votive}.items(): add(k, icon(f))
FISH = {'char': (27, None), 'vendace': (28, None), 'skyfin': (34, None), 'mudloach': (23, None), 'moonbream': (47, None), 'glasseel': (55, (0.62, 1.1, 1.6)), 'lampeye': (37, None)}
if len(sys.argv) > 5: FISH.update({k: (int(v), None) for k, v in (a.split('=') for a in sys.argv[5:])})
for k, (i, tn) in FISH.items():
    im = Image.open(REEF + '/fish_%d.png' % i).convert('RGBA'); im = im.crop(im.getbbox()); f = 30.0 / max(im.size)
    a = np.asarray(im.resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.BOX)).copy(); a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    add('f_i_' + k, tint(Image.fromarray(a), tn) if tn else Image.fromarray(a))
sheet = Image.new('RGBA', (768, 1500)); x = y = sh_ = 0; rects = {}
for k, im in sorted(spr.items(), key=lambda t: -t[1].height):
    if x + im.width + 2 > 768: x, y, sh_ = 0, y + sh_ + 2, 0
    sheet.paste(im, (x, y)); rects[k] = [x, y, im.width, im.height]; x += im.width + 2; sh_ = max(sh_, im.height)
sheet.crop((0, 0, 768, y + sh_)).save(OUT + '/reaches.png')
p = OUT + '/atlas.json'; at = json.load(open(p))
for k in [k for k, v in at.items() if v['f'] == 'reaches.png']: del at[k]
for k, r in rects.items():
    assert k not in at, k
    at[k] = {'f': 'reaches.png', 'r': r}
json.dump(at, open(p, 'w'), separators=(',', ':'))
print(len(rects), 'sprites', y + sh_)
