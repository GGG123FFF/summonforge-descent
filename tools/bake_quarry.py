#!/usr/bin/env python3
"""Bakes the Old Quarry (v1.5): art/quarry_ground.png and art/quarry.png (crane, banker bench, statues, bluestone,
fish, spear and hammer), and writes the og_* / wi_spear / wi_hammer / f_i_* rects into art/atlas.json.
  python3 -I tools/bake_quarry.py <Raven 32x32.png> <Pixel Reef Fish/Content> <project/art>
Floor, turf, trees, steps and water are Craftland's own tiles recoloured. The sawn walls, the fossil and the crane are
drawn here. Keep LIP1, LIP2, POOL and STEPS in step with world_dig.gd."""
import sys, json, math, random
import numpy as np
from PIL import Image, ImageDraw
RAVEN, REEF, OUT = sys.argv[1:4]
rnd = random.Random(150)
lev = Image.open(OUT + '/cl_lev.png').convert('RGBA'); dec = Image.open(OUT + '/cl_decor.png').convert('RGBA'); mv = Image.open(OUT + '/cl_minev.png').convert('RGBA')
def cut(im, x, y, w=32, h=32): return im.crop((x, y, x + w, y + h))
def ramp(l, stops):
    xs = [s[0] for s in stops]
    return np.stack([np.interp(l, xs, [s[1][k] for s in stops]) for k in range(3)], -1)
def lum(a): return a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11
def noise(w, h, cell, seed):
    r = np.random.RandomState(seed); gw, gh = w // cell + 2, h // cell + 2
    g = Image.fromarray((r.rand(gh, gw) * 255).astype('uint8')).resize((gw * cell, gh * cell), Image.BICUBIC)
    return np.asarray(g.crop((0, 0, w, h)), dtype='float32') / 255.0
def grain(w, h, seed): return np.repeat(np.repeat(np.random.RandomState(seed).rand(h // 2 + 1, w // 2 + 1), 2, 0), 2, 1).astype('float32')[:h, :w]
def fill(w, h, tiles, seed):
    r = random.Random(seed); im = Image.new('RGBA', (w, h))
    for y in range(0, h, 32):
        for x in range(0, w, 32): im.paste(r.choice(tiles), (x, y))
    return np.asarray(im).copy()
def seg_d(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay; t = np.clip(((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy), 0, 1)
    return np.hypot(px - ax - vx * t, py - ay - vy * t)
def up(m, n): o = np.zeros_like(m); o[:-n] = m[n:]; return o
def dn(m, n):
    if n == 0: return m
    o = np.zeros_like(m); o[n:] = m[:-n]; return o
def lf(m, n): o = np.zeros_like(m); o[:, :-n] = m[:, n:]; return o
def rt(m, n): o = np.zeros_like(m); o[:, n:] = m[:, :-n]; return o
def paint(g, m, c, k=1.0): g[m, :3] = (g[m, :3] * (1 - k) + np.array(c) * k).astype('uint8')

W, H = 2560, 1536
RIM, BASE, FACE = 56, 252, 150
LIP1 = [(0, 512), (768, 588), (1696, 528)]          # [from x, y of the edge]: upper bench
LIP2 = [(0, 976), (832, 1016), (1504, 944)]         # middle bench
STEPS = [(448, 1), (2064, 1), (1120, 2), (2336, 2)]  # [x, which wall]
POOL = (430, 1330, 250, 84)
yy, xx = np.mgrid[0:H, 0:W].astype('float32')
def steps(t):
    o = np.zeros(W, 'float32')
    for x, y in t: o[x:] = y
    return o
l1, l2 = steps(LIP1), steps(LIP2)

FLOOR = [(60, (108, 98, 86)), (95, (152, 140, 122)), (120, (178, 166, 144)), (150, (206, 194, 170)), (200, (230, 220, 198))]
DARKF = [(60, (84, 80, 78)), (95, (118, 112, 106)), (120, (142, 136, 126)), (150, (170, 162, 150)), (200, (200, 192, 178))]
dirt = [cut(lev, 1120 + x, 320 + y) for x in (0, 32, 64) for y in (0, 32, 64)]
peb = [cut(lev, 1792 + 32 * i, 896 + 32 * j) for i in range(2, 8) for j in range(0, 2)]
grass = [cut(lev, x, y) for x in (64, 96) for y in (64, 96)]; speck = [cut(lev, 1216 + 32 * i, 896 + 32 * j) for i in range(10) for j in range(8)]
wat = [cut(lev, 128 * i + 32 * a, 1888 + 32 * b) for i in range(4) for a in (1, 2) for b in (0, 1)]
g = fill(W, H, dirt * 2 + peb, 1); L = lum(g.astype('float32'))
tmean = L.reshape(H // 32, 32, W // 32, 32).mean((1, 3)); L = (L - np.repeat(np.repeat(tmean, 32, 0), 32, 1)) * 1.15 + 118      # tiles differ in tone; level them
L = L + (noise(W, H, 150, 2) - 0.5) * 34 + (grain(W, H, 3) - 0.5) * 9
n = noise(W, H, 88, 4) * 0.7 + noise(W, H, 26, 5) * 0.3
wet = np.clip((yy - 1080) / 400, 0, 1) * 0.16
a, b = ramp(L, FLOOR), ramp(L, DARKF); g[..., :3] = np.where((n < 0.40 + wet)[..., None], b, a).clip(0, 255).astype('uint8')
# spoil: scatters of chippings
r_ = np.random.RandomState(7)
for i in range(2400):
    x, y = int(r_.randint(4, W - 12)) // 2 * 2, int(r_.randint(270, H - 8)) // 2 * 2
    if n[y, x] > 0.52: continue
    w = int(r_.choice([4, 6, 8])); c = r_.choice([0, 1, 2]); g[y:y + 4, x:x + w, :3] = [(206, 196, 176), (150, 158, 172), (188, 172, 146)][c]; g[y + 4:y + 6, x:x + w, :3] = (92, 84, 76)
# the ways people walk: worn pale and rutted
PATH = [[(0, 800), (300, 806), (448, 760), (700, 850), (1120, 880), (1500, 850), (2064, 770), (2336, 820)], [(448, 480), (448, 390), (900, 420), (1300, 470), (1780, 410), (2064, 430), (2064, 500)],
        [(1120, 1190), (1120, 1250), (1560, 1230), (2064, 1210), (2336, 1190)], [(1120, 1250), (760, 1240)], [(2064, 700), (2064, 770)], [(448, 680), (448, 760)], [(1120, 880), (1120, 990)], [(2336, 820), (2336, 920)]]
d = np.full((H, W), 1e9, 'float32')
for pl in PATH:
    for p, q in zip(pl, pl[1:]): d = np.minimum(d, seg_d(xx, yy, *p, *q))
pm = d < 22 + noise(W, H, 40, 8) * 16 - 8 + grain(W, H, 9) * 6
g[pm, :3] = (g[pm, :3] * 0.45 + np.array((222, 210, 184)) * 0.55).astype('uint8'); paint(g, pm & ~dn(pm, 4), (120, 108, 92), 0.45)

# ---------------------------------------------------------------- sawn stone: courses of block, some with drill grooves
STRATA = [(212, 200, 172), (196, 182, 152), (218, 208, 184), (176, 160, 134), (142, 150, 166), (204, 192, 164), (186, 170, 142)]
def masonry(w, h, seed, first=0, course=30):
    r = random.Random(seed); im = Image.new('RGB', (w, h)); q = ImageDraw.Draw(im)
    y = 0; k = first
    while y < h:
        ch = course; base = STRATA[k % len(STRATA)]; x = -r.randrange(0, 60)
        while x < w:
            bw = r.randrange(44, 124) // 2 * 2; s = 0.90 + r.random() * 0.17; c = tuple(int(min(255, v * s)) for v in base)
            q.rectangle([x, y, x + bw - 1, y + ch - 1], fill=c)
            q.rectangle([x, y, x + bw - 1, y + 1], fill=tuple(min(255, int(v * 1.16)) for v in c)); q.rectangle([x, y, x + 1, y + ch - 1], fill=tuple(min(255, int(v * 1.08)) for v in c))
            if r.random() < 0.34:
                for gx in range(x + 8, x + bw - 6, 10): q.rectangle([gx, y + 4, gx + 1, y + ch - 6], fill=tuple(int(v * 0.86) for v in c))
            q.rectangle([x, y + ch - 2, x + bw - 1, y + ch - 1], fill=tuple(int(v * 0.52) for v in c)); q.rectangle([x + bw - 2, y, x + bw - 1, y + ch - 1], fill=tuple(int(v * 0.60) for v in c))
            if r.random() < 0.22: cx = x + r.randrange(6, bw - 6) // 2 * 2; q.rectangle([cx, y + 2, cx + 1, y + 11], fill=tuple(int(v * 0.6) for v in c)); q.rectangle([cx + 2, y + 10, cx + 3, y + 19], fill=tuple(int(v * 0.6) for v in c))
            x += bw
        y += ch; k += 1
    a = np.asarray(im).astype('float32') * (0.93 + 0.13 * grain(w, h, seed + 1))[..., None] * (0.90 + 0.2 * noise(w, h, 70, seed + 2))[..., None]
    return a.clip(0, 255).astype('uint8')
def wall(top, h, tex):          # lay a wall of height h whose top edge is at top(x)
    v = yy - top[None, :]; m = (v >= 0) & (v < h); vi = np.clip(v, 0, h - 1).astype(int); xi = xx.astype(int)
    g[m, :3] = tex[vi[m], xi[m]]
    sh = np.clip(v / h, 0, 1); k = (1.0 - 0.34 * sh)[..., None]; g[..., :3] = np.where(m[..., None], g[..., :3] * k, g[..., :3]).astype('uint8')
    return m
backm = wall(np.full(W, RIM, 'float32'), BASE - RIM, masonry(W, 200, 20, 2, 28))
m1 = wall(l1, FACE, masonry(W, 200, 40, 5)); m2 = wall(l2, FACE, masonry(W, 200, 60, 1))
for m in (backm, m1, m2):
    for i in range(14): e = dn(m, 2 * (i + 1)) & ~dn(m, 2 * i) & ~(backm | m1 | m2); paint(g, e, (44, 38, 44), 0.46 * (1 - i / 14.0))      # its shadow on the floor
for m in (m1, m2):
    e = m & ~dn(m, 6); paint(g, e, (240, 232, 210), 0.8); e = m & dn(m, 6) & ~dn(m, 10); paint(g, e, (90, 78, 68), 0.7)               # the worn lip
    side = ~m & (lf(m, 6) | rt(m, 6)) & ~dn(m, FACE) & ~up(m, FACE); paint(g, side, (96, 84, 74), 0.55)
    e = m & (rt(~m, 4) | lf(~m, 4)); e[:, :6] = False; e[:, -6:] = False; paint(g, e, (74, 64, 58), 0.6)

# ---------------------------------------------------------------- the old swimmer, in the back wall
im = Image.fromarray(g); FX, FY = 1230, 150
hw, hh = 340, 84; fo = Image.new('RGBA', (hw, hh)); q = ImageDraw.Draw(fo); BN, BL, BD = (246, 238, 214, 255), (255, 252, 238, 255), (150, 128, 100, 255)
def sp(t): return (76 + t * 250, 44 + math.sin(t * 5.2 + 0.4) * 10 * (0.4 + t))
for i in range(17):                                  # ribs, long in the middle
    t = 0.05 + i * 0.036; x, y = sp(t); ln = 26 * math.sin(min(1, (i + 2) / 13.0) * math.pi * 0.82 + 0.25)
    q.arc([x - 10, y - 2, x + 6, y + ln * 1.5], 270, 90, fill=BD, width=2); q.arc([x - 11, y - 3, x + 5, y + ln * 1.5 - 1], 270, 90, fill=BN, width=1)
for i in range(52):                                  # backbone, tapering to the tail
    t = i / 51.0; x, y = sp(t); s = 3.4 * (1 - t * 0.72); q.rectangle([x - s * .5, y - s, x + s * .5 + 1, y + s], fill=BN, outline=BD if s > 1.6 else None)
    if i % 2 == 0 and t < 0.8: q.line([(x, y - s), (x - 1, y - s - 4 * (1 - t))], fill=BN)
for (x, y), ang, n_ in (((96, 56), 0.95, 9), ((226, 52), 1.0, 6)):       # paddles, all little bones
    for f_ in range(4):
        for j in range(n_): a_ = ang + (f_ - 1.5) * 0.13; px = x + math.cos(a_) * j * 3.6 - f_; py = y + math.sin(a_) * j * 3.0; q.rectangle([px, py, px + 2, py + 1], fill=BN if (j + f_) % 2 else BL); q.point((px + 2, py + 2), fill=BD)
q.polygon([(74, 34), (60, 26), (40, 28), (4, 42), (2, 47), (40, 48), (70, 52), (78, 46)], fill=BN, outline=BD)           # skull, jaws open
q.polygon([(70, 54), (40, 54), (6, 60), (8, 64), (44, 64), (72, 60)], fill=BN, outline=BD); q.ellipse([50, 31, 61, 41], fill=(92, 76, 64, 255), outline=BD); q.ellipse([53, 34, 58, 39], outline=BN); q.line([(24, 38), (32, 35)], fill=BD)
for x in range(6, 44, 5): q.polygon([(x, 47), (x + 3, 47), (x + 1, 52)], fill=BL); q.polygon([(x + 3, 60), (x + 6, 60), (x + 4, 55)], fill=BL)
q.line([(6, 43), (58, 30)], fill=BL); fo = fo.resize((hw * 2, hh * 2), 0)
hol = Image.new('RGBA', fo.size); al = np.asarray(fo)[..., 3] > 0; k_ = al.copy()
for i in range(3): k_ = k_ | dn(k_, 2) | up(k_, 2) | lf(k_, 2) | rt(k_, 2)
ha = np.zeros(al.shape + (4,), 'uint8'); ha[k_] = (112, 94, 78, 165); hol = Image.fromarray(ha)
im.alpha_composite(hol, (FX - hw, FY - hh + 4)); im.alpha_composite(fo, (FX - hw, FY - hh)); g = np.asarray(im).copy()

# ---------------------------------------------------------------- the rim: turf over the edge, and trees standing on it
tf = fill(W, 128, grass * 4 + speck[40:], 12); ed = (RIM - 6 + noise(W, 8, 40, 13)[0] * 16 + noise(W, 8, 10, 14)[0] * 12)[None, :]; tm = np.zeros((H, W), bool); tm[:128] = yy[:128] < ed // 2 * 2
g[:128][tm[:128]] = tf[tm[:128]]; paint(g, dn(tm, 4) & ~tm, (52, 46, 40), 0.6); paint(g, tm & ~up(tm, 4), (60, 96, 30), 0.7)
# grass gets a hold wherever nobody walks
gt = fill(W, H, grass * 3 + speck, 15); wl = backm | m1 | m2 | tm; near = np.zeros((H, W), bool)
for k_ in (backm, m1, m2): near |= dn(k_, 46)
gm = (noise(W, H, 60, 16) * 0.6 + noise(W, H, 18, 17) * 0.4 + near * 0.05 + grain(W, H, 18) * 0.05 > 0.72) & ~wl & (d > 48) & (yy > BASE)
gl = lum(gt.astype('float32')); gc = ramp(gl, [(40, (58, 76, 42)), (90, (98, 118, 58)), (130, (136, 150, 80)), (180, (176, 184, 112))]).astype('uint8'); g[gm, :3] = gc[gm]; paint(g, ~gm & dn(gm, 4) & ~wl, (92, 82, 70), 0.4)
# the pool
wob = noise(W, H, 48, 21) * 16 - 8 + noise(W, H, 14, 22) * 6
wm = ((xx - POOL[0]) / POOL[2]) ** 2 + ((yy - POOL[1]) / POOL[3]) ** 2 < 1 + wob / 90
rim_ = (((xx - POOL[0]) / (POOL[2] + 18)) ** 2 + ((yy - POOL[1]) / (POOL[3] + 14)) ** 2 < 1 + wob / 90) & ~wm; paint(g, rim_, (112, 104, 94), 0.55)
w = fill(W, H, wat, 23).astype('float32'); c = ramp(lum(w), [(50, (22, 74, 92)), (85, (54, 138, 150)), (120, (190, 236, 226))]).astype('uint8'); g[wm, :3] = c[wm]
paint(g, wm & ~dn(wm, 12), (18, 58, 74), 0.8); paint(g, wm & ~dn(wm, 3), (24, 32, 44), 0.9)
for k_ in (up(wm, 3), rt(wm, 3), lf(wm, 3)): paint(g, wm & ~k_, (198, 238, 230), 0.7)
# the gully under Brann's bridge, down the left side of the middle bench
gy = (xx < 96 + noise(W, H, 40, 24) * 14) & (yy > l1[0] + FACE) & (yy < l2[0]) ; dp = np.clip((yy - 662) / 300, 0, 1)
g[gy, :3] = (np.stack([40 - 22 * dp, 34 - 18 * dp, 40 - 18 * dp], -1) + grain(W, H, 25)[..., None] * 8)[gy].astype('uint8'); e = ~gy & rt(gy, 6); paint(g, e, (236, 226, 202), 0.7); e = gy & lf(~gy, 10); paint(g, e, (120, 106, 92), 0.7)
im = Image.fromarray(g); q = ImageDraw.Draw(im)
# steps
st = np.asarray(cut(lev, 640, 1008, 128, 110)).astype('float32').copy(); st[..., :3] = ramp(lum(st), [(0, (52, 44, 42)), (60, (128, 114, 96)), (120, (198, 184, 156)), (170, (238, 228, 204))]); st = Image.fromarray(st.clip(0, 255).astype('uint8'))
for sx, k in STEPS:
    t = int((l1 if k == 1 else l2)[sx]); im.paste(st.crop((0, 0, 128, 82)), (sx - 64, t - 6)); im.paste(st.crop((0, 26, 128, 110)), (sx - 64, t + 74))
    for ex in (sx - 72, sx + 64): q.rectangle([ex, t - 10, ex + 7, t + FACE + 6], fill=(84, 74, 68)); q.rectangle([ex + 1, t - 10, ex + 3, t + FACE + 6], fill=(214, 202, 176))
O = (30, 26, 32, 255); W_ = [(56, 38, 26, 255), (98, 66, 42, 255), (138, 96, 60, 255), (180, 134, 86, 255)]
# rails: the skip road along the middle bench, and the tram out of the pit floor to the right
def rails(x0, x1, y):
    for x in range(x0, x1, 18): q.rectangle([x, y - 16, x + 7, y + 15], fill=W_[1][:3]); q.rectangle([x, y - 16, x + 7, y - 15], fill=W_[3][:3]); q.rectangle([x, y + 14, x + 7, y + 15], fill=(48, 36, 30)); q.rectangle([x + 6, y - 14, x + 7, y + 13], fill=W_[0][:3])
    for yy_ in (y - 9, y + 7): q.rectangle([x0 - 4, yy_ - 2, x1 + 4, yy_ - 1], fill=(206, 212, 222)); q.rectangle([x0 - 4, yy_, x1 + 4, yy_ + 1], fill=(126, 132, 148)); q.rectangle([x0 - 4, yy_ + 2, x1 + 4, yy_ + 3], fill=(52, 50, 60))
rails(560, 1380, 936); rails(1640, W, 1330)
for bx, by in ((548, 936), (1392, 936), (1628, 1330)): q.rectangle([bx - 8, by - 18, bx + 5, by + 17], fill=W_[2][:3], outline=O[:3]); q.rectangle([bx - 7, by - 17, bx + 4, by - 14], fill=W_[3][:3])
# Brann's bridge
q.rectangle([0, 774, 118, 829], fill=(34, 26, 24))
for x in range(0, 118, 12): q.rectangle([x, 772, x + 9, 827], fill=W_[2][:3]); q.rectangle([x, 772, x + 9, 774], fill=W_[3][:3]); q.rectangle([x + 8, 774, x + 9, 827], fill=W_[1][:3]); q.rectangle([x, 824, x + 9, 829], fill=W_[0][:3])
# trees along the rim, back row first
pines = [cut(dec, 0, 0, 84, 146), cut(dec, 85, 0, 72, 124)]
for x in sorted(range(-20, W, 74), key=lambda v: rnd.random()):
    o = rnd.choice(pines); x += rnd.randrange(-16, 16); yb = rnd.randrange(34, 54); im.alpha_composite(o, (max(0, x - o.width // 2), 0), (max(0, o.width // 2 - x), o.height - yb))
im.convert('RGB').quantize(255, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/quarry_ground.png')

# ================================================================ sprites
spr = {}
x2 = lambda i, k=2: i.resize((i.width * k, i.height * k), 0)
def add(k, i): spr[k] = i.crop(i.getbbox())
def half(w, h): i = Image.new('RGBA', (w, h)); return i, ImageDraw.Draw(i)
S = [(92, 80, 72, 255), (140, 126, 108, 255), (184, 170, 144, 255), (214, 202, 176, 255), (242, 234, 212, 255)]        # the quarry's own stone
B = [(38, 46, 68, 255), (66, 82, 116, 255), (100, 122, 160, 255), (144, 168, 202, 255), (206, 224, 244, 255)]           # bluestone
I_ = [(52, 52, 62, 255), (98, 102, 116, 255), (156, 162, 176, 255), (216, 222, 232, 255)]
def beam(q, x0, y0, x1, y1, w=5):
    q.line([(x0, y0), (x1, y1)], fill=O, width=w + 2); q.line([(x0, y0), (x1, y1)], fill=W_[2], width=w); q.line([(x0 - (w // 2 - 1), y0), (x1 - (w // 2 - 1), y1)], fill=W_[3], width=1); q.line([(x0 + w // 2 - 1, y0), (x1 + w // 2 - 1, y1)], fill=W_[1], width=1)
# the great crane: a mast on a turntable, stays, a jib out over the pit, and a treadwheel
im, q = half(168, 178); MX = 58
q.ellipse([MX - 34, 156, MX + 34, 176], fill=S[1], outline=O); q.ellipse([MX - 34, 153, MX + 34, 171], fill=S[2], outline=O); q.arc([MX - 32, 154, MX + 32, 169], 180, 330, fill=S[4])
beam(q, MX - 26, 162, MX - 3, 104, 4); beam(q, MX + 26, 162, MX + 3, 104, 4)
q.rectangle([MX - 5, 12, MX + 5, 164], fill=W_[2], outline=O); q.rectangle([MX - 4, 12, MX - 3, 163], fill=W_[3]); q.rectangle([MX + 3, 12, MX + 4, 163], fill=W_[1])
for y in (24, 62, 100, 138): q.rectangle([MX - 6, y, MX + 6, y + 4], fill=I_[1], outline=O); q.line([(MX - 5, y + 1), (MX + 5, y + 1)], fill=I_[3])
beam(q, MX + 2, 92, 158, 20, 6)
for i in range(1, 9): t = i / 9.0; q.line([(MX + 4 + t * 96, 91 - t * 72), (MX + 8 + t * 96, 95 - t * 72)], fill=W_[0])
for (a_, b_) in (((MX, 13), (156, 19)), ((MX, 13), (110, 53)), ((MX, 13), (4, 158))): q.line([a_, b_], fill=(74, 62, 52, 255)); q.line([(a_[0], a_[1] - 1), (b_[0], b_[1] - 1)], fill=(150, 130, 100, 255))
q.ellipse([MX - 5, 6, MX + 5, 16], fill=I_[1], outline=O); q.ellipse([152, 14, 164, 26], fill=I_[1], outline=O); q.ellipse([155, 17, 161, 23], fill=I_[3])
q.ellipse([MX - 54, 104, MX - 8, 150], outline=O, width=5); q.ellipse([MX - 53, 105, MX - 9, 149], outline=W_[2], width=3); q.ellipse([MX - 53, 105, MX - 9, 149], outline=W_[3], width=1)
cx, cy = MX - 31, 127
for i in range(8): a_ = i * math.pi / 4 + 0.2; q.line([(cx, cy), (cx + 19 * math.cos(a_), cy + 19 * math.sin(a_))], fill=W_[1], width=2)
q.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=I_[1], outline=O); q.point((cx - 1, cy - 1), fill=I_[3])
add('og_crane', x2(im)); CR_OFF = im.getbbox()
def block(w, h, d_, C, marks=True):                   # a sawn block: top face and front
    im, q = half(w, h + d_); q.rectangle([0, 0, w - 1, h + d_ - 1], fill=C[2], outline=O); q.rectangle([1, 1, w - 2, d_], fill=C[3]); q.line([(1, 1), (w - 2, 1)], fill=C[4]); q.line([(1, d_ + 1), (w - 2, d_ + 1)], fill=C[1])
    if marks:
        for x in range(4, w - 3, 6): q.line([(x, d_ + 3), (x, h + d_ - 5)], fill=C[1])
    q.line([(1, h + d_ - 2), (w - 2, h + d_ - 2)], fill=C[0]); return im
im = Image.new('RGBA', (52, 44)); im.alpha_composite(block(26, 13, 6, S), (0, 25)); im.alpha_composite(block(25, 13, 6, S, False), (26, 25)); im.alpha_composite(block(28, 13, 6, S), (9, 9)); add('og_stack', x2(im))
im = Image.new('RGBA', (40, 30)); im.alpha_composite(block(22, 12, 6, B), (0, 12)); im.alpha_composite(block(20, 12, 6, B, False), (20, 12)); add('og_bstack', x2(im))
add('og_block', x2(block(30, 18, 8, S))); add('og_fallen', x2(block(46, 40, 10, S)))
# the banker: a mason's bench, with a block on it and the tools where they were left
im, q = half(58, 40)
for x in (4, 47): q.rectangle([x, 24, x + 6, 38], fill=W_[1], outline=O); q.line([(x + 1, 25), (x + 1, 37)], fill=W_[2])
q.rectangle([0, 17, 57, 27], fill=W_[2], outline=O); q.line([(1, 18), (56, 18)], fill=W_[3]); q.line([(1, 22), (56, 22)], fill=W_[1]); im.alpha_composite(block(26, 11, 5, B, False), (14, 4))
for x in (20, 26, 32): q.line([(x, 5), (x, 8)], fill=I_[3]); q.point((x, 9), fill=O)
q.line([(44, 15), (52, 19)], fill=W_[1], width=2); q.rectangle([41, 11, 46, 16], fill=I_[2], outline=O); q.line([(4, 20), (11, 18)], fill=I_[2]); q.line([(4, 21), (7, 20)], fill=(196, 74, 62, 255)); add('og_banker', x2(im))
# what a steady hand makes of it
def carve(q, pts, C=B): q.polygon(pts, fill=C[2], outline=O)
def plinth(q, x0, x1, y, C=B): q.rectangle([x0, y, x1, y + 5], fill=C[2], outline=O); q.line([(x0 + 1, y + 1), (x1 - 1, y + 1)], fill=C[4]); q.line([(x0 + 1, y + 4), (x1 - 1, y + 4)], fill=C[0])
im, q = half(28, 40); plinth(q, 3, 24, 33); q.ellipse([5, 9, 22, 35], fill=B[2], outline=O); q.polygon([(6, 12), (6, 3), (11, 7), (16, 7), (21, 3), (21, 12), (19, 17), (8, 17)], fill=B[2], outline=O)          # owl
q.arc([6, 10, 21, 34], 100, 250, fill=B[4]); q.ellipse([7, 8, 12, 13], fill=B[4], outline=B[0]); q.ellipse([15, 8, 20, 13], fill=B[4], outline=B[0]); q.point((10, 11), fill=O); q.point((17, 11), fill=O); q.polygon([(12, 13), (15, 13), (13, 16)], fill=B[0])
for y in (20, 24, 28):
    for x in range(9 + (y // 4) % 2 * 2, 19, 4): q.arc([x - 1, y - 2, x + 2, y + 1], 0, 180, fill=B[0])
q.line([(19, 18), (21, 27)], fill=B[1]); add('og_owl', x2(im))
im, q = half(30, 40); plinth(q, 3, 26, 33); q.ellipse([7, 18, 24, 35], fill=B[2], outline=O); q.ellipse([4, 12, 15, 23], fill=B[2], outline=O); q.polygon([(9, 13), (8, 1), (12, 3), (13, 13)], fill=B[2], outline=O); q.polygon([(13, 13), (15, 1), (18, 4), (16, 14)], fill=B[1], outline=O)   # hare
q.arc([8, 19, 23, 34], 190, 300, fill=B[4]); q.line([(6, 14), (8, 13)], fill=B[4]); q.line([(10, 4), (10, 12)], fill=B[4]); q.point((7, 17), fill=O); q.arc([14, 22, 25, 35], 180, 280, fill=B[0]); q.ellipse([21, 27, 26, 32], fill=B[4], outline=O); q.rectangle([7, 29, 10, 33], fill=B[3], outline=O); add('og_hare', x2(im))
im, q = half(28, 36); plinth(q, 6, 21, 30); q.rectangle([10, 12, 17, 30], fill=B[2], outline=O); q.line([(11, 13), (11, 29)], fill=B[4]); q.line([(16, 13), (16, 29)], fill=B[0]); q.ellipse([1, 4, 26, 15], fill=B[1], outline=O); q.ellipse([1, 2, 26, 12], fill=B[3], outline=O); q.arc([3, 3, 24, 11], 150, 330, fill=B[4])  # sundial
for a_ in range(0, 180, 30): q.point((13 + 9 * math.cos(math.radians(a_)), 7 + 3 * math.sin(math.radians(a_))), fill=B[0])
q.polygon([(13, 8), (13, 0), (20, 8)], fill=(204, 156, 64, 255), outline=O); add('og_dial', x2(im))
im, q = half(26, 56); plinth(q, 1, 24, 50); plinth(q, 4, 21, 45); q.polygon([(6, 45), (9, 9), (13, 2), (16, 9), (19, 45)], fill=B[2], outline=O); q.line([(9, 43), (11, 10)], fill=B[4]); q.line([(17, 44), (15, 10)], fill=B[0])               # the lamp needle
q.ellipse([10, 16, 15, 21], fill=(255, 214, 120, 255), outline=O)
for y in (26, 31, 36): q.line([(11, y), (15, y)], fill=B[0]); q.line([(11, y + 1), (15, y + 1)], fill=B[3])
add('og_needle', x2(im))
# the eighth stone, rough and dressed
im, q = half(24, 46); q.polygon([(3, 44), (2, 16), (6, 5), (12, 1), (18, 4), (21, 14), (22, 44)], fill=B[1], outline=O); q.polygon([(4, 42), (4, 17), (7, 7), (12, 3), (14, 12), (12, 42)], fill=B[2]); q.line([(4, 38), (4, 17), (7, 7), (12, 2)], fill=B[3])
q.ellipse([8, 15, 16, 23], outline=B[0]); q.ellipse([10, 17, 14, 21], outline=B[4])
for x, y in ((6, 30), (15, 34), (9, 37), (17, 24)): q.line([(x, y), (x + 2, y + 1)], fill=B[0])
add('og_eighth', x2(im))
# bluestone in the rock, its icon, a lantern on a pole
sil = np.asarray(cut(mv, 165, 320, 54, 60)).astype('float32').copy(); l = lum(sil); cr = sil[..., 2] > sil[..., 0] * 1.04
sil[..., :3] = np.where(cr[..., None], ramp(l, [(30, (30, 40, 70)), (90, (74, 102, 160)), (150, (142, 176, 226)), (200, (226, 240, 255))]), ramp(l, [(0, (30, 26, 28)), (45, (84, 74, 66)), (90, (142, 128, 108)), (140, (190, 176, 150)), (200, (232, 222, 200))])); add('og_vein', Image.fromarray(sil.clip(0, 255).astype('uint8')))
im, q = half(16, 46); q.rectangle([4, 6, 7, 45], fill=W_[1], outline=O); q.line([(5, 7), (5, 44)], fill=W_[3]); q.line([(5, 6), (12, 6), (12, 9)], fill=I_[1]); q.rectangle([9, 9, 15, 18], fill=I_[0], outline=O); q.rectangle([10, 11, 14, 16], fill=(255, 214, 120, 255)); q.point((12, 13), fill=(255, 252, 226, 255)); add('og_lamp', x2(im))
def icon(f, line=O):
    im = Image.new('RGBA', (16, 16)); f(ImageDraw.Draw(im)); s = im.copy(); p = im.load(); o = s.load()
    for y in range(16):
        for x in range(16):
            if p[x, y][3] == 0 and any(0 <= x + a < 16 and 0 <= y + b < 16 and p[x + a, y + b][3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): o[x, y] = line
    return x2(s)
def f_blue(q): q.polygon([(2, 6), (8, 3), (13, 6), (13, 11), (7, 14), (2, 11)], fill=B[2]); q.polygon([(2, 6), (8, 3), (13, 6), (7, 9)], fill=B[4]); q.polygon([(7, 9), (13, 6), (13, 11), (7, 14)], fill=B[1]); q.line([(4, 9), (4, 11)], fill=B[3]); q.point((9, 11), fill=B[3])
add('og_bluestone', icon(f_blue))
rv = Image.open(RAVEN).convert('RGBA')
def weapon(c, r):
    t = cut(rv, c * 32, r * 32); a = np.asarray(t).copy(); red = (a[..., 0] > a[..., 2] * 1.7) & (a[..., 3] > 0); l = lum(a.astype('float32')); a[red, :3] = ramp(l, [(20, (56, 38, 26)), (90, (122, 82, 50)), (150, (186, 138, 88))]).astype('uint8')[red]; t = Image.fromarray(a); return t.crop(t.getbbox())
add('wi_spear', x2(weapon(4, 91), 2)); add('wi_hammer', x2(weapon(4, 92), 2))
FISH = {'stoneperch': (17, (0.92, 0.98, 0.72)), 'chalkdace': (33, (1.18, 1.22, 1.16)), 'oldswimmer': (32, (0.92, 0.86, 0.66))}
for k, (i, tn) in FISH.items():
    im = Image.open(REEF + '/fish_%d.png' % i).convert('RGBA'); im = im.crop(im.getbbox()); f = 30.0 / max(im.size)
    a = np.asarray(im.resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.BOX)).astype('float32').copy(); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); a[..., :3] = (a[..., :3] * 0.35 + lum(a)[..., None] * 0.65 if k == 'chalkdace' else a[..., :3]) * np.array(tn); add('f_i_' + k, Image.fromarray(a.clip(0, 255).astype('uint8')))
sheet = Image.new('RGBA', (768, 1200)); x = y = sh_ = 0; rects = {}
for k, im in sorted(spr.items(), key=lambda t: -t[1].height):
    if x + im.width + 2 > 768: x, y, sh_ = 0, y + sh_ + 2, 0
    sheet.paste(im, (x, y)); rects[k] = [x, y, im.width, im.height]; x += im.width + 2; sh_ = max(sh_, im.height)
sheet.crop((0, 0, 768, y + sh_)).save(OUT + '/quarry.png')
p = OUT + '/atlas.json'; at = json.load(open(p))
for k in [k for k, v in at.items() if v['f'] == 'quarry.png']: del at[k]
for k, r in rects.items():
    assert k not in at, k
    at[k] = {'f': 'quarry.png', 'r': r}
json.dump(at, open(p, 'w'), separators=(',', ':'))
print(len(rects), 'sprites', y + sh_, 'crane box', CR_OFF)
