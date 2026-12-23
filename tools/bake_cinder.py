#!/usr/bin/env python3
"""Bakes the ground of the Cinder Stair (v2.6): art/cinder_ground.png, one baked pixel to two of the world's, from (576, 3584).
The basalt walls, the obsidian flags, the cut-stone road with its two flights of steps, the dais round the gate and the mouths
the lava runs out of. Also art/cinder_runes.png, the dais's inlay, which pulses. Shapes match the constants in world_core.gd and
world_land.gd (cin_x0/cin_x1, CINDER_ROAD, CINDER_LANDINGS, GATE), and the lava comes from art/lava.json, so run bake_lava.py first.
  python3 -I tools/bake_cinder.py project/art"""
import sys, json, math
import numpy as np
from PIL import Image
OUT = sys.argv[1]; X0, Y0, X1, Y1 = 576, 3584, 1984, 4780; W, H = (X1 - X0) // 2, (Y1 - Y0) // 2 + 48; HC = H - 48      # 48 spare rows, so the last rocks have rocks in front of them
CIN_X0, CIN_X1, CIN_END = 720.0, 1840.0, 4300.0; GATE = (1280, 4176)
yy, xx = np.mgrid[0:H, 0:W]; wx, wy = xx * 2.0 + X0 + 1, yy * 2.0 + Y0 + 1
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16.0; BAY = B4[yy % 4, xx % 4]
def hx(*s): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s], 'float32')
FLOOR = hx('0d0a12', '18131d', '251d29', '352a37', '493b48', '63515a', '847074')
ROAD = hx('120d16', '241b25', '3b2e38', '56454c', '746063', '95807c', 'bda69a')
WALL = hx('08060c', '120e17', '1f1823', '2f2532', '453745', '64515f', '8d7780')
ASH = hx('1a171b', '29252a', '3b353b', '50484c', '675d5e', '82766f', 'a09388')
OBS = hx('0a0714', '150f24', '241a3a', '382955', '543f7a', '7d62a8', 'b79ade')
WARM = hx('1c0a10', '3a1218', '64201c', '963422', 'cc5228', 'f0843a', 'ffc868')
def hash_f(a, b): return float(((a * 73856093) ^ (b * 19349663)) & 0xffff) / 65535.0
def vn1(x, s): i = math.floor(x); f = x - i; u = f * f * (3 - 2 * f); return hash_f(i, s) * (1 - u) + hash_f(i + 1, s) * u
def noise(cell, seed, w=W, h=H):
    r = np.random.RandomState(seed); q = r.rand(h // cell + 3, w // cell + 3); y, x = np.mgrid[0:h, 0:w] / float(cell); i, j = y.astype(int), x.astype(int); u, v = y - i, x - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
    return (q[i, j] * (1 - v) + q[i, j + 1] * v) * (1 - u) + (q[i + 1, j] * (1 - v) + q[i + 1, j + 1] * v) * u
def plates(cx, cy, seed, jit=.8, asp=1.0, warp=0.0, row=.0):
    """nearest two seeds: distance, gap to the next, which one, and the offset from its middle"""
    r = np.random.RandomState(seed); gw, gh = W // cx + 6, H // cy + 6; jx, jy = (r.rand(gh, gw) - .5) * jit * cx, (r.rand(gh, gw) - .5) * jit * cy
    X = xx + (noise(7, seed + 1) - .5) * warp; Y = yy + (noise(7, seed + 2) - .5) * warp; ix, iy = xx // cx + 3, yy // cy + 3
    d1 = np.full((H, W), 1e9); d2 = d1.copy(); who = np.zeros((H, W), int); ox = np.zeros((H, W)); oy = np.zeros((H, W))
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            v, u = np.clip(iy + dy, 0, gh - 1), np.clip(ix + dx, 0, gw - 1); ex = X - ((u - 3 + .5 + row * (v % 2)) * cx + jx[v, u]); ey = (Y - ((v - 3 + .5) * cy + jy[v, u])) * asp; d = np.hypot(ex, ey)
            n = d < d1; d2 = np.where(n, d1, np.minimum(d2, d)); who = np.where(n, v * gw + u, who); ox = np.where(n, ex, ox); oy = np.where(n, ey, oy); d1 = np.where(n, d, d1)
    return d1, d2 - d1, who, ox, oy
def pick(pal, t): return pal[np.clip(np.floor(t + .22 + BAY * .56), 0, len(pal) - 1).astype(int)]
im = np.zeros((H, W, 3), 'float32'); tn = np.random.RandomState(3).rand(200000)

# ---- how far everything is from everything
Lx = np.array([CIN_X0 + 14 + 74 * vn1(y / 210.0, 7) for y in wy[:, 0]]); Rx = np.array([CIN_X1 - 14 - 74 * vn1(y / 210.0, 19) for y in wy[:, 0]])
low = np.clip((wy[:, 0] - 4286) / 30.0, 0, 1); Lx = Lx * (1 - low) + 742 * low; Rx = Rx * (1 - low) + 1818 * low
rag = (noise(5, 60) - .5) * 5 + (noise(12, 61) - .5) * 5
wall = np.maximum(Lx[:, None] - wx, wx - Rx[:, None]) / 2.0 + rag * .5; wall = np.maximum(wall, (wy - 4652) / 2.0)      # > 0: inside the rock, in baked pixels
lava = json.load(open(OUT + '/lava.json')); heat = np.full((H, W), 1e9)
for st in lava['streams']:
    for q in st['solid']: heat = np.minimum(heat, np.hypot(wx - q[0], wy - q[1]) - 18)
    if st['pool']: p = st['pool']; heat = np.minimum(heat, (np.hypot((wx - p[0]) / p[2], (wy - p[1]) / p[3]) - 1) * p[3] - 4)
lake = np.maximum(np.maximum(742 - wx, wx - 1818), np.maximum(4330 - wy, wy - 4650)); heat = np.minimum(heat, np.maximum(lake, 0) * 1.0 + 6)
fire = np.hypot(wx - 1106, (wy - 3706) * 1.2) - 10
glow = np.clip(1 - np.maximum(heat, 0) / 92.0, 0, 1) ** 1.5; glow = np.maximum(glow, .8 * np.clip(1 - np.maximum(fire, 0) / 74.0, 0, 1) ** 1.6)
def segd(path):
    d = np.full((H, W), 1e9)
    for (ax, ay), (bx, by) in zip(path, path[1:]): vx, vy = bx - ax, by - ay; t = np.clip(((wx - ax) * vx + (wy - ay) * vy) / (vx * vx + vy * vy), 0, 1); d = np.minimum(d, np.hypot(wx - ax - vx * t, wy - ay - vy * t))
    return d
road = np.minimum.reduce([segd([(1280, 3560), (1280, 4220)]), segd([(1240, 3724), (1080, 3748), (946, 3750)]), segd([(1300, 3800), (1400, 3884), (1500, 3890)])])
for c, r in (((1280, 3716), 118.0), ((1280, 3970), 84.0), ((1280, 4152), 150.0)): road = np.minimum(road, np.maximum(0, np.hypot(wx - c[0], wy - c[1]) - r + 40))
down = np.clip((wy - 3640) / 620.0, 0, 1)
shade = np.clip(1 + wall / 13.0, 0, 1) * 1.5 + np.clip(1 - (wy - 3608) / 26.0, 0, 1) * 1.2          # dark under the walls

def light(col, pal_t, warm_bias=0.0, amt=1.0):
    """firelight: near lava a pixel goes over to the warm ramp, the lit faces first, in a clean dither"""
    k = glow * amt * (1.0 + warm_bias); m = k * 1.25 - .12 > BAY; o = col.copy(); w = WARM[np.clip(np.floor(pal_t * .82 + k * 1.9 - .55 + BAY * .5), 0, 6).astype(int)]; o[m] = o[m] * .28 + w[m] * .72; return o

# ---- the floor: big flags of black stone, with cold ash lying in the hollows
d1, gap, who, ox, oy = plates(23, 14, 11, .85, 1.35, 4.0); f1, f2, f3 = noise(3, 12), noise(9, 13), noise(34, 14)
t = 3.05 + (tn[who] - .5) * 1.5 + (f1 - .5) * .9 - down * .75 - shade
edge = gap < 3.0; t = np.where(edge & (ox + oy * 1.2 < 0), t + 1.25, np.where(edge, t - 1.0, t)); joint = gap < 1.15; t = np.where(joint, .35 - shade * .3, t)
chip = (noise(4, 15) > .80) & (tn[who + 7] > .45); t = np.where(chip & ~joint, t - .8, t); t = np.where(np.roll(chip, 1, 0) & ~chip & ~joint, t + .6, t)
crack = (np.abs(noise(11, 16) - .5) < .016) & (tn[who + 31] > .55) & ~joint; t = np.where(crack, .7, t); t = np.where(np.roll(crack, 1, 0) & ~crack & ~joint, t + .9, t)
im[:] = pick(FLOOR, t)
ash = f3 * .62 + f2 * .38 + (f1 - .5) * .10 - down * .10; am = ash > .575 + BAY * .07; at_ = 2.75 + (f1 - .5) * 1.7 + (noise(2, 17) > .86) * 1.1 - down * .85 - shade; lip = am & ~np.roll(am, 1, 0); at_ = np.where(lip, at_ + .9, at_); im[am] = pick(ASH, at_)[am]
un = ~am & np.roll(am, 1, 0); im[un] *= .72; ft = np.where(am, at_, t)
im = light(im, ft); hot = joint & ~am & (glow > .50 + tn[who + 3] * .35); im[hot] = WARM[np.where(glow[hot] > .78, 5, 4)]
# loose stones
r = np.random.RandomState(19)
for _ in range(330):
    x, y = r.randint(6, W - 8), r.randint(16, H - 8)
    if wall[y, x] > -4 or road[y, x] < 66 or wy[y, x] > 4286: continue
    s = r.choice([2, 2, 3, 3, 4]); q = (np.hypot((xx[y - 4:y + 5, x - 5:x + 6] - x) / (s * 1.15), (yy[y - 4:y + 5, x - 5:x + 6] - y) / (s * .85)) < 1); u = im[y - 4:y + 5, x - 5:x + 6]
    sh = np.roll(np.roll(q, 1, 0), 1, 1) & ~q; u[sh] *= .45; b = np.clip(3.6 - (yy[y - 4:y + 5, x - 5:x + 6] - y) * .9 - (xx[y - 4:y + 5, x - 5:x + 6] - x) * .45 - down[y, x], 1, 6).astype(int); pal = FLOOR * (1 - glow[y, x] * .5) + WARM * glow[y, x] * .5; u[q] = pal[b][q]

# ---- the road: cut stone laid in courses, whole blocks only, so its edge is broken but never blurred
BW, BH = 16, 9; ry = yy // BH; rx0 = (xx + (ry % 2) * (BW // 2) + (ry * 5 % 3)) // BW; bx = (xx + (ry % 2) * (BW // 2) + (ry * 5 % 3)) % BW; by = yy % BH; bid = (ry * 97 + rx0 * 13) % 50000
cxp = np.clip(xx - bx + BW // 2, 0, W - 1); cyp = np.clip(ry * BH + BH // 2, 0, H - 1); rc = road[cyp, cxp]; keep = (rc < 56) | ((rc < 72) & (tn[bid] > .46)); keep &= cyp * 2 + Y0 < 4280
bt = 3.55 + (tn[bid + 1] - .5) * 1.15 + (f1 - .5) * .95 - down * .95 - shade * .7
bt = np.where((by == 1) | (bx == 1), bt + 1.35, bt); bt = np.where((by == BH - 2) | (bx == BW - 1), bt - 1.0, bt); bt = np.where((by == 0) | (bx == 0), .5, bt)
nick = (tn[bid + 5] > .72) & (np.hypot(bx - 13 * (tn[bid + 6] > .5), (by - 7) * 1.3) < 3.2); bt = np.where(nick, 1.1, bt); worn = (np.abs(noise(9, 71) - .5) < .02) & (tn[bid + 8] > .6); bt = np.where(worn, 1.2, bt)
rim = keep & ~np.roll(keep, -1, 0); under = ~keep & np.roll(keep, 1, 0); under2 = ~keep & np.roll(keep, 2, 0) & ~under; im[under] *= .34; im[under2] *= .62
rs = pick(ROAD, bt); rs = light(rs, bt, 0, .8); im[keep] = rs[keep]; im[rim] = ROAD[0]
drift = keep & (ash > .645 + BAY * .06); im[drift] = pick(ASH, at_ + .2)[drift]

# ---- the two flights of steps
def flight(y):
    x0, x1 = (1216 - X0) // 2, (1344 - X0) // 2; top = (y - Y0) // 2 - 3; n = np.random.RandomState(y); dk = float(np.clip((y - 3640) / 620.0, 0, 1))
    for s in range(3):
        for j in range(12):
            Y = top + s * 12 + j; row = np.zeros(x1 - x0)
            if j < 7: row += [4.3, 3.9, 3.7, 3.6, 3.7, 4.2, 5.9][j] - s * .28
            else: row += [.6, 1.9, 1.5, 1.1, .4][j - 7]
            for k, X in enumerate(range(x0, x1)):
                v = row[k] + (f1[Y, X] - .5) * (1.0 if j < 7 else .8); g = (X - x0 + s * 11) % 21
                if j < 6 and g == 0: v = 1.4
                if j < 6 and g == 1: v += .8
                if 7 < j < 11 and (X - x0 + s * 7) % 16 == 0: v = .5
                if j == 6 and tn[X * 3 + s * 71 + y] > .88: v = 2.6
                im[Y, X] = ROAD[int(np.clip(math.floor(v - dk * .8 + BAY[Y, X]), 0, 6))]
    for sx in (x0 - 8, x1):                    # a cheek of dressed stone each side, higher than the steps
        for j in range(-4, 40):
            Y = top + j
            for i in range(8):
                v = 4.3 + (f1[Y, sx + i] - .5) * .7 + (1.3 if i == 0 or j == -4 else 0) - (1.4 if i == 7 else 0); v = .6 if (j + 4) % 15 == 14 else v + (1.0 if (j + 4) % 15 == 0 else 0)
                if j >= 35: v = 2.2 - (j - 35) * .35 - (i % 4 == 3)
                im[Y, sx + i] = ROAD[int(np.clip(math.floor(v - dk * .8 + BAY[Y, sx + i]), 0, 6))]
        q = slice(top + 40, top + 43); im[q, sx:sx + 8] *= .4
        im[top - 2:top + 41, sx + 8:sx + 10] *= .5
flight(3842)

# ---- the dais round the gate: rings of cut obsidian standing a step above the court
gx, gy = wx - GATE[0], wy - GATE[1]; R = np.hypot(gx, gy); th = np.arctan2(gy, gx); D0 = 112
im[(np.hypot(gx, gy - 9) < D0) & (R >= D0)] = ROAD[0]; sk = (np.hypot(gx, gy - 14) < D0) & (np.hypot(gx, gy - 9) >= D0); im[sk] *= .5
side = (np.hypot(gx, gy - 7) < D0) & (R >= D0); im[side] = pick(OBS, 2.1 - (np.floor(th * 14 / math.tau * 4) % 2) * .5 + (f1 - .5))[side]
def ring(a, b, n, pal, base, off=0.0):
    m = (R >= a) & (R < b); u = (th / math.tau * n + off) % 1.0; w_ = R * math.tau / n / 2.0; k = np.floor(th / math.tau * n + off).astype(int) % n; q = tn[(k * 37 + int(a) * 11) % 200000]
    nx, ny = gx / np.maximum(R, 1), gy / np.maximum(R, 1); lit = -(nx * .55 + ny * .85)
    v = base + (q - .5) * 1.1 + (f1 - .5) * .9; e0, e1 = R - a, b - R; v = np.where(e1 < 4, v + lit * 1.7, v); v = np.where(e0 < 4, v - lit * 1.7, v); tx = -ny * .55 + nx * .85
    v = np.where(u * w_ < 1.9, v + tx * 1.1 * -1, v); v = np.where((u * w_ < .9) | (e0 < 1.8), .3, v); im[m] = pick(pal, v)[m]
ring(94, D0, 40, OBS, 3.3); ring(66, 88, 20, ROAD, 3.0, .5); ring(0, 60, 12, OBS, 2.4); gl = np.clip(1 - np.maximum(R - 40, 0) / 96.0, 0, 1)
chan = ((R >= 88) & (R < 94)) | ((R >= 60) & (R < 66)); im[chan] = OBS[1]
pv = (gl * .85 > BAY) & (R > 40) & (R < 210) & ~chan & (wall < 0) & (wy < 4296); im[pv] = im[pv] * .80 + np.array((84, 52, 150)) * .20
ru = np.zeros((H, W), bool); ru |= ((R >= 90) & (R < 92.2)) | ((R >= 62) & (R < 64.2)); GL = ['101/111/010/010/111', '010/101/111/101/010', '111/100/110/100/111', '110/011/010/110/011', '101/010/101/010/101', '011/110/010/011/110', '111/101/010/101/111', '010/111/010/111/101']
for i in range(16):
    a = (i + .5) / 16 * math.tau; X, Y = int((GATE[0] + 77 * math.cos(a) - X0) / 2), int((GATE[1] + 77 * math.sin(a) - Y0) / 2)
    for j, l in enumerate(GL[i % 8].split('/')):
        for k, c in enumerate(l):
            if c == '1': ru[Y - 2 + j, X - 1 + k] = True
im[ru] = OBS[4]; ra = np.zeros((H, W, 4), 'uint8'); ra[ru] = (206, 170, 255, 255); near = (np.roll(ru, 1, 0) | np.roll(ru, -1, 0) | np.roll(ru, 1, 1) | np.roll(ru, -1, 1)) & ~ru; ra[near] = (142, 92, 232, 120)

flight(4048)                              # cut down into the dais

# ---- the walls: basalt columns, stepping up and away from the ravine
d1, gap, who, ox, oy = plates(11, 9, 31, .42, 1.15, 0, .5); ids = np.unique(who[wall > -1.0]); hn = noise(26, 33); hn2 = noise(9, 34); cells = []
order = np.argsort(who.ravel(), kind='stable'); sw = who.ravel()[order]; a0 = np.searchsorted(sw, ids); a1 = np.searchsorted(sw, ids, 'right')
for i, a, b in zip(ids, a0, a1):
    p = order[a:b]; py, px = p // W, p % W; my, mx = int(py.mean()), int(px.mean()); w = wall[my, mx]
    if w < 0.5: continue
    h = 3 + min(w, 46) * .50 + (hn[my, mx] - .5) * 13 * min(1, w / 14) + (tn[i] - .5) * 6 * min(1, w / 8); cells.append((my, mx, py, px, int(max(2, h)), i, w))
wallpix = np.zeros((H, W), bool)
foot = np.zeros((H, W), bool)
for my, mx, py, px, h, i, w in cells: foot[py, px] = True
for k in (1, 2, 3, 4): s = np.roll(foot, k, 0) | np.roll(foot, k, 1) | np.roll(foot, -k, 1); m = s & ~foot & (wy < 4640); im[m] *= .80
G = glow.copy(); G = np.maximum(G, 0)
for my, mx, py, px, h, i, w in sorted(cells, key=lambda c: c[0]):
    bot = {}
    for Y, X in zip(py, px): bot[X] = max(bot.get(X, -1), Y)
    g = G[min(H - 1, my + 3), mx]; pale = min(1.0, w / 40.0); xl, xr = min(bot), max(bot)
    for X, Yb in bot.items():                  # the face below the top: upright, ribbed, and lit from underneath where there's lava
        f = (X - xl) / max(1, xr - xl)
        for k in range(h):
            Y = Yb - k
            if not 0 <= Y < H: continue
            v = 2.7 - abs(f - .30) * 2.4 + (f1[Y, X] - .5) * .8 - (1.1 if X in (xl, xr) else 0) + (.5 if k == h - 1 else 0) - max(0, 4 - k) * .28; u = g * (1.15 - k / (h + 9.0)) * 1.15
            if u - .08 > BAY[Y, X]: im[Y, X] = WARM[int(np.clip(v * .85 + u * 2.1 - .5 + BAY[Y, X] * .4, 0, 6))] * .86 + WALL[2] * .14
            else: im[Y, X] = WALL[int(np.clip(math.floor(v - .35 + BAY[Y, X]), 0, 6))]
    Yt = py - h; ok = (Yt >= 0); t = 2.75 + (tn[i + 3] - .5) * 1.3 + (f1[py, px] - .5) * .8 + pale * .3 + (hn2[my, mx] - .5) * .9
    ed = gap[py, px] < 2.2; tl = ox[py, px] + oy[py, px] < 0; t = np.where(ed & tl, t + 1.75, np.where(ed, t - .9, t)); t = np.where((gap[py, px] < .7) & ~tl, .4, t); e = (tn[i + 9] > .82) & (np.abs(ox[py, px] * .6 + oy[py, px]) < .7); t = np.where(e, t - 1.2, t)
    c = WALL[np.clip(np.floor(t + BAY[py, px]), 0, 6).astype(int)]; wm = g * 1.0 + np.where(ed & ~tl, .12, 0) - .30 > BAY[py, px]; c[wm] = WARM[np.clip(np.floor(t[wm] * .7 + g * 1.4), 0, 6).astype(int)] * .8 + WALL[2] * .2
    im[Yt[ok], px[ok]] = c[ok]

# ---- where the lava comes out: a round mouth of dressed stone in the rock
for x, y in [st['solid'][0] for st in lava['streams']]:
    q = np.hypot((wx - x) / 1.0, (wy - y) / .92); a = np.arctan2(wy - y, wx - x); k = np.floor(a / math.tau * 11).astype(int); u = (a / math.tau * 11) % 1.0; o = (q >= 27) & (q < 40)
    s = (np.hypot(wx - x - 3, (wy - y - 6) / .92) < 41) & (q >= 40); im[s] *= .4; li = -((wx - x) * .5 + (wy - y) * .85) / np.maximum(q, 1); v = 3.6 + (tn[k + 40 + x] - .5) + (f1 - .5) * .8 + np.where(q > 36.5, li * 1.6, 0) - np.where(q < 30, li * 1.4, 0); v = np.where((u * q * math.tau / 11 < 2.4) | (q > 38.6), .4, v)
    im[o] = pick(ROAD, v)[o]; b = o & (q < 31.5) & (BAY < .75); im[b] = WARM[np.where(q[b] < 29, 5, 4)]; i_ = q < 27; im[i_] = WARM[np.clip(1.2 + (q / 27.0) ** 3 * 2.2 + BAY, 0, 6).astype(int)][i_]

# ---- the rim: roots, leaf mould and shadow where the rock goes in under the trees
out = np.maximum(632 - wx, wx - 1928) / 2.0 + (noise(6, 81) - .5) * 14; so = out > 0; im[so] = pick(hx('0d120d', '141c12', '1d2917', '2a3a1e', '3a4d28'), 1.4 + (f1 - .5) * 1.6 + (noise(2, 82) > .8))[so]; b = so & ~np.roll(so, 1, 1) | so & ~np.roll(so, -1, 1); im[b] = (10, 12, 10)
Image.fromarray(im[:HC].clip(0, 255).astype('uint8')).save(OUT + '/cinder_ground.png')
ra[(wy < 4120) & (np.abs(wx - 1280) < 82)] = 0
ys, xs = np.nonzero(ra[..., 3]); bb = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1); Image.fromarray(ra).crop(bb).save(OUT + '/cinder_runes.png'); print('ground', im.shape, 'runes at', bb[0] * 2 + X0, bb[1] * 2 + Y0, (bb[2] - bb[0]) * 2, (bb[3] - bb[1]) * 2)
