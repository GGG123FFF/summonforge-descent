#!/usr/bin/env python3
"""Bakes the Amber Waste (v1.6): art/waste_ground.png and art/waste.png (domes, houses, stalls, lions, palms, the sun
floor, icons, fish), and writes the wa_* / f_i_* rects into art/atlas.json.
  python3 -I tools/bake_waste.py <TilesetDesert.png> <Pixel Reef Fish/Content> <project/art>
Houses, stalls, lions, pillars and bones are Ninja Adventure's desert tileset (CC0) at 2x with the domes in turquoise.
Cliff, slabs, turf and water are Craftland's, recoloured. The dunes, the Great Dome and the icons are drawn here.
Keep the shapes in step with world_waste.gd."""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
DES, REEF, OUT = sys.argv[1:4]
rnd = random.Random(160)
lev = Image.open(OUT + '/cl_lev.png').convert('RGBA'); des = Image.open(DES).convert('RGBA'); dec = Image.open(OUT + '/cl_decor.png').convert('RGBA'); mv = Image.open(OUT + '/cl_minev.png').convert('RGBA')
def cut(im, x, y, w=32, h=32): return im.crop((x, y, x + w, y + h))
def ramp(l, st): return np.stack([np.interp(l, [s[0] for s in st], [s[1][k] for s in st]) for k in range(3)], -1)
def lum(a): return a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2
    return np.asarray(Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC).crop((0, 0, w, h)), 'float32') / 255
def seg_d(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay; t = np.clip(((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy + 1e-6), 0, 1); return np.hypot(px - ax - vx * t, py - ay - vy * t)
def dn(m, n):
    o = np.zeros_like(m); o[n:] = m[:-n]; return o
def up(m, n):
    o = np.zeros_like(m); o[:-n] = m[n:]; return o
def paint(g, m, c, k=1.0): g[m, :3] = (g[m, :3] * (1 - k) + np.array(c) * k).astype('uint8')
def fill(w, h, tiles, seed):
    r = random.Random(seed); im = Image.new('RGBA', (w, h))
    for y in range(0, h, 32):
        for x in range(0, w, 32): im.paste(r.choice(tiles), (x, y))
    return np.asarray(im).copy()
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47
x2 = lambda i, k=2: i.resize((i.width * k, i.height * k), 0)
big = lambda a: np.repeat(np.repeat(a, 2, 0), 2, 1)

W, H = 2816, 1664; BASE = 262                                        # BASE: the foot of the red cliff
SQUARE = (900, 860, 300, 150); OASIS = (1560, 1080, 270, 112); SUN = (2330, 500, 140, 100); DIG = (2000, 800, 2560, 1110)
PATHS = [[(0, 960), (330, 950), (640, 880), (900, 860)], [(900, 860), (1240, 900), (1560, 910), (1900, 900), (2060, 920)], [(900, 860), (900, 660), (900, 560)], [(1560, 910), (1760, 700), (2060, 560), (2330, 500)], [(2330, 500), (2330, 300)],
         [(900, 860), (880, 1080), (760, 1300), (700, 1420)], [(2280, 1110), (2400, 1300), (2600, 1440)], [(1560, 1230), (1700, 1380), (2000, 1430), (2400, 1300)], [(900, 560), (560, 470), (360, 420)]]
hw, hh = W // 2, H // 2; yy, xx = np.mgrid[0:hh, 0:hw].astype('float32'); X, Y = xx * 2, yy * 2
pd = np.full((hh, hw), 1e9, 'float32')
for pl in PATHS:
    for a, b in zip(pl, pl[1:]): pd = np.minimum(pd, seg_d(X, Y, *a, *b))
def ell(c, k=1.0): return ((X - c[0]) / (c[2] * k)) ** 2 + ((Y - c[1]) / (c[3] * k)) ** 2
flat = np.clip(1.5 - pd / 60, 0, 1); flat = np.maximum(flat, np.clip(2.0 - ell(SQUARE, 1.25), 0, 1)); flat = np.maximum(flat, np.clip(2.2 - ell(OASIS, 1.2), 0, 1)); flat = np.maximum(flat, np.clip(2.0 - ell(SUN, 1.2), 0, 1))
dx = np.maximum(np.maximum(DIG[0] - X, X - DIG[2]), np.maximum(DIG[1] - Y, Y - DIG[3])); flat = np.maximum(flat, np.clip(1.0 - dx / 70, 0, 1)); flat = np.maximum(flat, np.clip(1.2 - (Y - BASE) / 90, 0, 1))
# dunes: long backs that climb slowly to a crest and drop away on the far side, wandering as the wind did
w1 = noise(hw, hh, 170, 1); w2 = noise(hw, hh, 60, 2); w3 = noise(hw, hh, 220, 3)
d = Y * 1.0 + X * 0.34 + (w1 - .5) * 380 + (w2 - .5) * 70; per = 150.0; s = (d / per) % 1.0
amp = np.clip((w3 - 0.28) * 2.4, 0, 1) * (1 - flat)
tone = np.where(s < 0.74, 0.40 + 0.42 * (s / 0.74), 0.86 - 1.0 * np.sin((s - 0.74) / 0.26 * math.pi) * 0.62)
rip = 0.055 * np.sin(d / 3.4 + (w2 - .5) * 22 + np.sin(X / 37.0) * 1.3) * (0.4 + 0.6 * (1 - flat))
v = 0.62 * (1 - amp) + tone * amp + rip + (noise(hw, hh, 110, 5) - .5) * 0.16 + (np.random.RandomState(6).rand(hh, hw) - .5) * 0.05
v = v - np.clip((Y - (H - 150)) / 420, 0, 1)
SAND = [(0.0, (128, 78, 62)), (0.18, (172, 108, 70)), (0.36, (206, 144, 84)), (0.52, (226, 172, 102)), (0.66, (240, 196, 126)), (0.80, (250, 216, 154)), (1.0, (255, 238, 196))]
q = np.floor(np.clip(v, 0, 1) * 13 + (BAYER[yy.astype(int) % 4, xx.astype(int) % 4]) * 0.9) / 13
g = np.zeros((hh, hw, 4), 'uint8'); g[..., 3] = 255; g[..., :3] = ramp(np.clip(q, 0, 1), SAND)
crest = (amp > 0.35) & (s > 0.715) & (s < 0.745); paint(g, crest, (255, 246, 214), 0.9)
# trodden ways
wob = noise(hw, hh, 20, 8) * 16 - 8 + (np.random.RandomState(9).rand(hh, hw) - .5) * 9
pm = pd < 24 + wob; paint(g, pm, (214, 164, 112), 0.55); paint(g, pm & ~dn(pm, 2), (160, 104, 70), 0.45); paint(g, ~pm & dn(pm, 1), (255, 232, 184), 0.6)
g = big(g); Yf, Xf = np.mgrid[0:H, 0:W].astype('float32')
def ellf(c, k=1.0): return ((Xf - c[0]) / (c[2] * k)) ** 2 + ((Yf - c[1]) / (c[3] * k)) ** 2
# the square: slabs, worn, with sand blown over the edges
CLAY = [(0, (84, 56, 48)), (45, (150, 104, 76)), (90, (206, 156, 112)), (140, (238, 200, 152)), (200, (255, 236, 200))]
def recol(im, st, green=None):
    a = np.asarray(im).astype('float32').copy(); l = lum(a); out = ramp(l, st)
    if green is not None: gm = (a[..., 1] > a[..., 0] * 1.03) & (a[..., 1] > a[..., 2]); out[gm] = ramp(l, green)[gm]
    a[..., :3] = out; return Image.fromarray(a.clip(0, 255).astype('uint8'))
pv96 = np.asarray(recol(cut(lev, 1600, 320, 96, 96), CLAY)); pv = np.tile(pv96, (H // 96 + 1, W // 96 + 1, 1))[:H, :W]
nf = noise(W, H, 34, 11) * .6 + noise(W, H, 12, 12) * .4
pvd = np.full((H, W), 9.0, 'float32')
for c, k in ((SQUARE, 1.0), (SUN, 1.22)): pvd = np.minimum(pvd, ellf(c, k))
st = (np.abs(Xf - 900) < 46) & (Yf > 520) & (Yf < 800); sl = ((pvd < 1.0 + (nf - .5) * 0.5) | (st & (nf > 0.36))) & (nf < 0.80 + 0.12 * (pvd < 0.5)); g[sl, :3] = (pv[sl, :3] * 0.88 + g[sl, :3] * 0.12).astype('uint8'); paint(g, ~sl & dn(sl, 3), (150, 98, 70), 0.4)
# the sun floor: where the mosaic was. Twelve rays; the game lays them back
cx, cy = SUN[0], SUN[1]; u, w_ = (Xf - cx) // 4 * 4, (Yf - cy) / 0.72 // 4 * 4; r = np.hypot(u, w_); bed = r < 132; paint(g, bed, (120, 80, 66), 0.75); paint(g, (r >= 124) & (r < 132), (232, 200, 150), 0.8); ang = np.degrees(np.arctan2(w_, u)) % 30; paint(g, bed & (r > 30) & (r < 124) & ((ang < 1.6) | (ang > 28.4)), (90, 58, 52), 0.8)
# the buried street: what's left of the house walls, a course or two high
im = Image.fromarray(g); q_ = ImageDraw.Draw(im)
def wall_(x0, y0, x1, y1):
    q_.rectangle([x0 - 2, y0 - 2, x1 + 2, y1 + 16], fill=(96, 58, 50)); q_.rectangle([x0 + 2, y1 + 17, x1 + 8, y1 + 20], fill=(176, 120, 78)); q_.rectangle([x0, y0 + 14, x1, y1 + 14], fill=(142, 92, 68)); q_.rectangle([x0, y0, x1, y1 + 6], fill=(226, 184, 134)); q_.rectangle([x0, y0, x1, y0 + 2], fill=(255, 232, 188)); q_.rectangle([x0, y1 + 5, x1, y1 + 7], fill=(112, 70, 56))
    for x in range(x0 + 10, x1 - 6, 26): q_.rectangle([x, y1 + 8, x + 1, y1 + 14], fill=(108, 68, 56)); q_.rectangle([x + 6, y0 + 4, x + 7, y1 + 4], fill=(198, 150, 104))
for t in ((2030, 836, 2150, 846), (2190, 836, 2250, 846), (2030, 846, 2042, 960), (2238, 846, 2250, 900), (2320, 830, 2520, 840), (2320, 840, 2332, 930), (2508, 840, 2520, 1010), (2060, 1050, 2180, 1060), (2230, 1050, 2300, 1060), (2400, 1064, 2520, 1074)): wall_(*t)
g = np.asarray(im).copy()
# the oasis: turf creeping out from the water, and the water
wobf = noise(W, H, 48, 21) * 16 - 8 + noise(W, H, 14, 22) * 6
gr = fill(W, H, [cut(lev, x, y) for x in (64, 96) for y in (64, 96)] * 3 + [cut(lev, 1216 + 32 * i, 896 + 32 * j) for i in range(10) for j in range(8)], 13); e = ellf(OASIS)
gm = e < 1.0 + (0.62 + (nf - .5) * 1.6); gc = ramp(lum(gr.astype('float32')), [(40, (62, 84, 44)), (85, (92, 124, 54)), (120, (132, 160, 72)), (170, (190, 200, 112))]).astype('uint8'); g[gm] = np.dstack([gc, np.full((H, W), 255, 'uint8')])[gm]; paint(g, ~gm & dn(gm, 4), (150, 100, 66), 0.5); paint(g, gm & ~up(gm, 4), (206, 200, 120), 0.5)
wm = e < 1 + wobf / 90; rim = (e < 1.16 + wobf / 90) & ~wm; paint(g, rim, (214, 178, 122), 0.85)
wat = [cut(lev, 128 * i + 32 * a, 1888 + 32 * b) for i in range(4) for a in (1, 2) for b in (0, 1)]; w = fill(W, H, wat, 23).astype('float32'); c = ramp(lum(w), [(50, (20, 104, 124)), (85, (48, 176, 180)), (120, (206, 250, 236))]).astype('uint8'); g[wm, :3] = c[wm]; paint(g, wm & ~dn(wm, 12), (24, 88, 104), 0.7); paint(g, wm & ~dn(wm, 3), (60, 40, 44), 0.9)
for k_ in (up(wm, 3),): paint(g, wm & ~k_, (214, 250, 238), 0.7)
im = Image.fromarray(g)
# the red cliff along the north, with the plateau going off above it
RED = [(0, (44, 20, 30)), (45, (104, 48, 44)), (90, (170, 84, 60)), (140, (222, 134, 88)), (200, (250, 196, 140))]; blk = cut(lev, 512, 0, 192, 288); ba = np.asarray(blk).astype('float32').copy(); sandm = (ba[..., 0] > 150) & (ba[..., 1] > 120); l = lum(ba); o = ramp(l, RED); o[sandm] = ramp(l[sandm] / 255, [(0.3, (206, 144, 84)), (0.6, (240, 196, 126)), (0.85, (255, 232, 184))]); ba[..., :3] = o; blk = Image.fromarray(ba.clip(0, 255).astype('uint8'))
for x in range(0, W, 32):
    c_ = 32 * rnd.randrange(1, 5)
    for yk in range(0, 64, 32): im.paste(cut(blk, c_, 64 + 32 * rnd.randrange(3)), (x, yk))
    im.paste(cut(blk, c_, 160), (x, 38), cut(blk, c_, 160)); im.paste(cut(blk, c_, 192), (x, 70), cut(blk, c_, 192))
    for k in range(4): im.paste(cut(blk, 32 * (1 + (x // 32 + k) % 4), 224), (x, 102 + 32 * k))
    b_ = cut(blk, 32 * (1 + (x // 32) % 4), 256); im.paste(b_, (x, BASE - 32), b_)
g = np.asarray(im).copy(); cl = (Yf > 74) & (Yf < BASE)
st_ = np.floor((Yf + noise(W, H, 90, 31) * 26) / 22).astype(int) % 3; paint(g, cl & (st_ == 1), (120, 44, 44), 0.20); paint(g, cl & (st_ == 2), (255, 190, 120), 0.12)      # bands in the rock
for i in range(16): e_ = (Yf >= BASE + 2 * i) & (Yf < BASE + 2 * i + 2); paint(g, e_, (70, 34, 48), 0.48 * (1 - i / 16.0))
Image.fromarray(g).convert('RGB').quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/waste_ground.png')

# ================================================================ sprites
spr = {}
def add(k, i): spr[k] = i.crop(i.getbbox())
TEAL = [(40, (18, 40, 56)), (90, (34, 92, 108)), (130, (52, 146, 150)), (170, (102, 206, 192)), (225, (228, 255, 240))]
def teal(i):
    a = np.asarray(i).astype('float32').copy(); m_ = (a[..., 1] > a[..., 0] * 1.05) & (a[..., 1] > a[..., 2] * 1.25) & (a[..., 3] > 0); a[m_, :3] = ramp(lum(a), TEAL)[m_]; return Image.fromarray(a.clip(0, 255).astype('uint8'))
P = {'wa_dome': (1, 0, 45, 48), 'wa_tower': (50, 0, 45, 80), 'wa_flat': (96, 0, 64, 48), 'wa_long': (160, 0, 96, 64), 'wa_step': (256, 0, 64, 64), 'wa_terr': (96, 48, 64, 64), 'wa_shop': (32, 82, 64, 78)}
for k, b in P.items(): add(k, x2(teal(cut(des, *b)) if k != 'wa_shop' else teal(cut(des, *b))))
for k, b in {'wa_well': (2, 51, 28, 29), 'wa_pil': (32, 48, 16, 32), 'wa_pilf': (0, 80, 32, 16), 'wa_font': (0, 96, 32, 48), 'wa_lion': (0, 144, 32, 48), 'wa_st_b': (96, 112, 32, 32), 'wa_basin': (128, 112, 32, 32), 'wa_st_g': (96, 144, 32, 32), 'wa_st_r': (32, 160, 32, 32), 'wa_st_y': (64, 160, 32, 32),
             'wa_bkr': (96, 176, 16, 16), 'wa_bky': (112, 176, 16, 16), 'wa_dry': (128, 144, 16, 16), 'wa_dry2': (144, 144, 16, 16), 'wa_dead': (128, 160, 32, 32), 'wa_palm0': (160, 160, 32, 32), 'wa_palm1': (192, 160, 32, 32), 'wa_palm3': (160, 64, 64, 48), 'wa_pot0': (224, 160, 16, 16), 'wa_pot1': (224, 176, 16, 16),
             'wa_skull': (256, 176, 16, 16), 'wa_ribs': (272, 176, 16, 16), 'wa_shell': (288, 176, 16, 16), 'wa_bone': (304, 176, 16, 16)}.items(): add(k, x2(cut(des, *b)))
O = (24, 26, 34, 255); C = [(150, 96, 70, 255), (204, 156, 108, 255), (236, 204, 156, 255), (252, 238, 214, 255), (255, 252, 244, 255)]; T = [(18, 40, 56, 255), (30, 84, 102, 255), (48, 136, 144, 255), (92, 196, 186, 255), (214, 250, 236, 255)]; GD = [(150, 92, 34, 255), (214, 152, 56, 255), (252, 214, 110, 255)]
# the Great Dome: a drum and a dome over a walled gate, with a tower at each shoulder
im = Image.new('RGBA', (190, 172)); q = ImageDraw.Draw(im); cx_, top = 95, 22
q.rectangle([56, 78, 134, 128], fill=C[2], outline=O); q.rectangle([57, 79, 66, 127], fill=C[3]); q.rectangle([122, 79, 133, 127], fill=C[1])
for i in range(6): X_ = 62 + i * 12; q.rectangle([X_, 88, X_ + 5, 104], fill=T[0], outline=O); q.ellipse([X_, 84, X_ + 5, 90], fill=T[0], outline=O); q.line([(X_ + 1, 89), (X_ + 1, 103)], fill=T[2])
pts = []
for i in range(41): t_ = math.pi * i / 40; pts.append((cx_ - 46 * math.cos(t_) * (1.0 + 0.10 * math.sin(t_) ** 2), 82 - 50 * math.sin(t_) ** 0.82))
pts.insert(21, (cx_, 20)); q.polygon(pts, fill=T[2], outline=O)
msk = Image.new('L', im.size); ImageDraw.Draw(msk).polygon(pts, fill=255); sh = Image.new('RGBA', im.size); s_ = ImageDraw.Draw(sh)
s_.ellipse([96, 24, 160, 110], fill=T[1]); s_.ellipse([52, 34, 112, 104], fill=T[2]); s_.ellipse([60, 38, 92, 72], fill=T[3]); s_.ellipse([66, 42, 80, 56], fill=T[4])
for i in range(-3, 4): s_.arc([cx_ - abs(i) * 16 - 1, 20, cx_ + abs(i) * 16 + 1, 146], 180 if i < 0 else 270, 270 if i < 0 else 360, fill=T[1] if i > -2 else T[2])
for i in range(9): X_ = 52 + i * 11; s_.polygon([(X_, 80), (X_ + 5, 70), (X_ + 10, 80)], fill=GD[1]); s_.line([(X_ + 1, 79), (X_ + 5, 71)], fill=GD[2])
im.paste(sh, (0, 0), Image.composite(sh.split()[3], Image.new('L', im.size), msk)); q = ImageDraw.Draw(im); q.line(pts + [pts[0]], fill=O); q.line([(cx_, 6), (cx_, 21)], fill=O, width=3); q.line([(cx_, 6), (cx_, 20)], fill=GD[1]); q.ellipse([cx_ - 4, 10, cx_ + 4, 18], fill=GD[2], outline=O); q.ellipse([cx_ - 3, 2, cx_ + 3, 8], fill=GD[2], outline=O); q.rectangle([50, 79, 140, 84], fill=C[3], outline=O)
wl = cut(des, 272, 64, 48, 48); tw = teal(cut(des, 224, 64, 48, 96)); im.alpha_composite(wl, (40, 118)); im.alpha_composite(wl, (100, 118)); im.alpha_composite(wl, (70, 118)); im.alpha_composite(tw, (0, 74)); im.alpha_composite(tw, (142, 74)); q = ImageDraw.Draw(im)
q.rectangle([80, 128, 110, 165], fill=C[3], outline=O); q.pieslice([82, 126, 108, 152], 180, 360, fill=T[0], outline=O); q.rectangle([82, 139, 108, 165], fill=T[0]); q.line([(82, 139), (82, 165)], fill=O); q.line([(108, 139), (108, 165)], fill=O); q.arc([80, 122, 110, 152], 180, 360, fill=GD[1]); q.rectangle([91, 146, 99, 165], fill=(255, 206, 120, 255)); q.rectangle([93, 148, 97, 165], fill=(255, 240, 190, 255)); im.paste((0, 0, 0, 0), (0, 166, 190, 172)); add('wa_great', x2(im))
# red boulders, the sunglass in the rock
def red(i): return recol(i, RED)
add('wa_rock', red(cut(dec, 194, 0, 58, 52)))
sil = np.asarray(cut(mv, 165, 320, 54, 60)).astype('float32').copy(); l = lum(sil); cr = sil[..., 2] > sil[..., 0] * 1.04; sil[..., :3] = np.where(cr[..., None], ramp(l, [(30, (150, 70, 20)), (90, (240, 150, 40)), (150, (255, 214, 110)), (200, (255, 250, 220))]), ramp(l, RED)); add('wa_vein', Image.fromarray(sil.clip(0, 255).astype('uint8')))
def half(w, h): i = Image.new('RGBA', (w, h)); return i, ImageDraw.Draw(i)
# the sun floor, whole
im, q = half(140, 140)
for i in range(12):
    a0 = i * 30; q.pieslice([8, 8, 131, 131], a0, a0 + 30, fill=[(226, 116, 52, 255), (240, 168, 64, 255), (250, 208, 104, 255)][i % 3]); a1 = math.radians(a0 + 15)
    q.polygon([(70 + 26 * math.cos(a1 - .3), 70 + 26 * math.sin(a1 - .3)), (70 + 60 * math.cos(a1), 70 + 60 * math.sin(a1)), (70 + 26 * math.cos(a1 + .3), 70 + 26 * math.sin(a1 + .3))], fill=(255, 236, 170, 255)); q.arc([8, 8, 131, 131], a0, a0 + 30, fill=T[2], width=6)
q.ellipse([46, 46, 93, 93], fill=(255, 224, 130, 255), outline=T[1]); q.ellipse([50, 50, 89, 89], fill=(255, 240, 190, 255))
q.ellipse([59, 62, 64, 68], fill=T[1]); q.ellipse([75, 62, 80, 68], fill=T[1]); q.arc([58, 62, 81, 80], 20, 160, fill=(190, 92, 50, 255), width=2)
a = np.asarray(im).astype('float32').copy(); gr_ = 0.86 + 0.24 * np.random.RandomState(4).rand(140, 140); a[..., :3] *= gr_[..., None]; m_ = (np.random.RandomState(5).rand(140, 140) < 0.02); a[m_, :3] *= .7; a[::7, :, :3] *= .9; a[:, ::7, :3] *= .9; im = Image.fromarray(a.clip(0, 255).astype('uint8')).resize((264, 190), 0); spr['wa_sun'] = im
# lamps and pots for the farm, a sign, a rug, a glass bench
im, q = half(16, 40); q.rectangle([6, 16, 9, 38], fill=GD[0], outline=O); q.line([(7, 17), (7, 37)], fill=GD[2]); q.rectangle([3, 36, 12, 39], fill=GD[1], outline=O); q.polygon([(7, 0), (13, 8), (10, 17), (5, 17), (2, 8)], fill=(255, 180, 70, 255), outline=O); q.polygon([(7, 3), (10, 8), (8, 14), (6, 14), (4, 8)], fill=(255, 240, 180, 255)); add('wa_lampsun', x2(im))
im, q = half(16, 40); q.rectangle([6, 16, 9, 38], fill=(98, 102, 116, 255), outline=O); q.line([(7, 17), (7, 37)], fill=(216, 222, 232, 255)); q.rectangle([3, 36, 12, 39], fill=(98, 102, 116, 255), outline=O); q.ellipse([1, 2, 14, 16], fill=T[2], outline=O); q.ellipse([4, 4, 11, 13], fill=T[4]); q.line([(7, 2), (7, 0)], fill=O); add('wa_lampsea', x2(im))
im, q = half(28, 34)
for x in (2, 24): q.rectangle([x, 2, x + 2, 33], fill=GD[0], outline=O)
q.rectangle([1, 1, 27, 4], fill=GD[1], outline=O)
for i, (x, l_, c_) in enumerate(((7, 9, (255, 180, 70, 255)), (12, 14, T[3]), (17, 11, (240, 116, 90, 255)), (21, 16, (190, 150, 230, 255)))): q.line([(x, 4), (x, 4 + l_)], fill=O); q.polygon([(x, 4 + l_), (x + 2, 8 + l_), (x, 13 + l_), (x - 2, 8 + l_)], fill=c_, outline=O)
add('wa_chime', x2(im))
im, q = half(50, 34); q.rectangle([4, 20, 8, 32], fill=(98, 66, 42, 255), outline=O); q.rectangle([41, 20, 45, 32], fill=(98, 66, 42, 255), outline=O); q.rectangle([0, 14, 49, 22], fill=(138, 96, 60, 255), outline=O); q.line([(1, 15), (48, 15)], fill=(180, 134, 86, 255))
for x, c_ in ((5, (255, 180, 70, 255)), (14, T[3]), (33, (240, 116, 90, 255)), (42, (190, 150, 230, 255))): q.ellipse([x - 3, 6, x + 3, 14], fill=c_, outline=O); q.rectangle([x - 1, 2, x + 1, 6], fill=c_, outline=O); q.point((x - 1, 8), fill=(255, 255, 255, 255))
q.polygon([(20, 14), (24, 4), (28, 14)], fill=(255, 140, 60, 255)); q.polygon([(22, 14), (24, 8), (26, 14)], fill=(255, 230, 140, 255)); add('wa_bench', x2(im))
im, q = half(46, 30); q.rectangle([0, 2, 45, 27], fill=(158, 52, 58, 255), outline=(70, 22, 34, 255)); q.rectangle([3, 5, 42, 24], outline=GD[2]); q.polygon([(22, 7), (32, 14), (22, 22), (12, 14)], fill=T[2], outline=GD[2]); [q.line([(x, 0), (x, 2)], fill=GD[2]) or q.line([(x, 27), (x, 29)], fill=GD[2]) for x in range(1, 45, 4)]; add('wa_rug', x2(im))
def icon(f):
    im = Image.new('RGBA', (16, 16)); f(ImageDraw.Draw(im)); s = im.copy(); p = im.load(); o = s.load()
    for y in range(16):
        for x in range(16):
            if p[x, y][3] == 0 and any(0 <= x + a < 16 and 0 <= y + b < 16 and p[x + a, y + b][3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): o[x, y] = O
    return x2(s)
def f_glass(q): q.polygon([(3, 12), (5, 4), (9, 1), (13, 6), (11, 13)], fill=(240, 150, 40)); q.polygon([(5, 4), (9, 1), (9, 8), (5, 9)], fill=(255, 224, 130)); q.line([(6, 5), (6, 8)], fill=(255, 252, 226)); q.point((11, 7), fill=(255, 236, 170))
def f_tile(q): q.polygon([(2, 5), (9, 2), (13, 7), (12, 12), (5, 13)], fill=(226, 116, 52)); q.polygon([(4, 6), (9, 4), (10, 8), (6, 10)], fill=(250, 208, 104)); q.line([(5, 12), (11, 11)], fill=T[2])
def f_date(q):
    for x, y in ((5, 6), (9, 5), (7, 9), (11, 9), (4, 11), (8, 12)): q.ellipse([x - 2, y - 2, x + 1, y + 2], fill=(150, 70, 34)); q.point((x - 1, y - 1), fill=(232, 150, 84))
    q.line([(7, 4), (9, 0)], fill=(170, 140, 60))
def f_pear(q): q.ellipse([4, 4, 11, 14], fill=(214, 58, 88)); q.ellipse([5, 5, 8, 9], fill=(250, 130, 140)); [q.point(p_, fill=(255, 236, 200)) for p_ in ((9, 7), (6, 11), (9, 11))]; q.line([(5, 3), (10, 3)], fill=(110, 160, 70)); q.point((6, 2), fill=(250, 210, 90)); q.point((9, 2), fill=(250, 210, 90))
def f_rose(q): [q.polygon([(7 + 5 * math.cos(a_), 8 + 5 * math.sin(a_)), (7 + 3 * math.cos(a_ + 1), 8 + 3 * math.sin(a_ + 1)), (7, 8)], fill=[(214, 150, 104), (240, 188, 138), (190, 118, 84)][i % 3]) for i, a_ in enumerate([k * 0.9 for k in range(7)])]; q.ellipse([5, 6, 9, 10], fill=(255, 224, 184))
def f_aloe(q): [q.polygon([(7, 14), (x, y), (9, 14)], fill=c_) for x, y, c_ in ((1, 5, (74, 132, 92)), (14, 5, (74, 132, 92)), (4, 1, (108, 170, 116)), (11, 1, (108, 170, 116)), (7, 0, (152, 206, 140)))]
for k, f in {'wa_sunglass': f_glass, 'wa_suntile': f_tile, 'wa_date': f_date, 'wa_pear': f_pear, 'wa_rose': f_rose, 'wa_aloe': f_aloe}.items(): add(k, icon(f))
FISH = {'pupfish': (30, (1.0, 1.0, 1.0)), 'mirrorback': (40, (1.0, 1.0, 1.0)), 'sunscale': (58, (1.05, 0.92, 0.7))}
for k, (i, tn) in FISH.items():
    im = Image.open(REEF + '/fish_%d.png' % i).convert('RGBA'); im = im.crop(im.getbbox()); f = 30.0 / max(im.size); a = np.asarray(im.resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.BOX)).astype('float32').copy(); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); a[..., :3] *= np.array(tn); add('f_i_' + k, Image.fromarray(a.clip(0, 255).astype('uint8')))
sheet = Image.new('RGBA', (900, 1600)); x = y = sh_ = 0; rects = {}
for k, im in sorted(spr.items(), key=lambda t: -t[1].height):
    if x + im.width + 2 > 900: x, y, sh_ = 0, y + sh_ + 2, 0
    sheet.paste(im, (x, y)); rects[k] = [x, y, im.width, im.height]; x += im.width + 2; sh_ = max(sh_, im.height)
sheet.crop((0, 0, 900, y + sh_)).save(OUT + '/waste.png')
p = OUT + '/atlas.json'; at = json.load(open(p))
for k in [k for k, v in at.items() if v['f'] == 'waste.png']: del at[k]
for k, r_ in rects.items():
    assert k not in at, k
    at[k] = {'f': 'waste.png', 'r': r_}
json.dump(at, open(p, 'w'), separators=(',', ':')); print(len(rects), 'sprites', y + sh_)
