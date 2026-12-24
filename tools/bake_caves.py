#!/usr/bin/env python3
"""Bakes the cave rooms (v2.8): art/cave_<room>.png for camp, seacave, fallcave, choir, carvers and the guild vault (cave_vault,
and cave_vault_b before its floor's relaid). One baked pixel to two of the room's, the whole 1280x720 view, so (x, y) here is
(2x, 2y) there. The floor you can walk is RM_X0..RM_X1 by RM_Y0..RM_Y1 in world_core.gd, and always lies inside the painted one.
  python3 -I tools/bake_caves.py project/art [only]"""
import sys, math
import numpy as np
from PIL import Image
OUT = sys.argv[1]; ONLY = sys.argv[2] if len(sys.argv) > 2 else ''; W, H = 640, 360 + 40; yy, xx = np.mgrid[0:H, 0:W]
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16.0; BAY = B4[yy % 4, xx % 4]
TN = np.random.RandomState(3).rand(200000)
def hx(s): s = s.split(); return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s], 'float32')
def noise(cell, seed):
    r = np.random.RandomState(seed); q = r.rand(H // cell + 3, W // cell + 3); y, x = yy / float(cell), xx / float(cell); i, j = y.astype(int), x.astype(int); u, v = y - i, x - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
    return (q[i, j] * (1 - v) + q[i, j + 1] * v) * (1 - u) + (q[i + 1, j] * (1 - v) + q[i + 1, j + 1] * v) * u
def plates(cx, cy, seed, jit=.8, asp=1.0, warp=0.0, row=.0):
    r = np.random.RandomState(seed); gw, gh = W // cx + 6, H // cy + 6; jx, jy = (r.rand(gh, gw) - .5) * jit * cx, (r.rand(gh, gw) - .5) * jit * cy
    X = xx + (noise(7, seed + 1) - .5) * warp; Y = yy + (noise(7, seed + 2) - .5) * warp; ix, iy = xx // cx + 3, yy // cy + 3
    d1 = np.full((H, W), 1e9); d2 = d1.copy(); who = np.zeros((H, W), int); ox = np.zeros((H, W)); oy = np.zeros((H, W))
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            v, u = np.clip(iy + dy, 0, gh - 1), np.clip(ix + dx, 0, gw - 1); ex = X - ((u - 3 + .5 + row * (v % 2)) * cx + jx[v, u]); ey = (Y - ((v - 3 + .5) * cy + jy[v, u])) * asp; d = np.hypot(ex, ey)
            n = d < d1; d2 = np.where(n, d1, np.minimum(d2, d)); who = np.where(n, v * gw + u, who); ox = np.where(n, ex, ox); oy = np.where(n, ey, oy); d1 = np.where(n, d, d1)
    return d1, d2 - d1, who, ox, oy
def bricks(bw, bh, seed, off=.5):
    ry = yy // bh; s = ((ry % 2) * bw * off).astype(int) + (ry * 5 % 3) + seed; rx = (xx + s) // bw; return (xx + s) % bw, yy % bh, (ry * 97 + rx * 13 + seed * 7) % 50000
def roll(m, dy, dx): return np.roll(m, (dy, dx), (0, 1))

class Room:
    def __init__(s, cold, lit, seed, lights, amb=0.0):
        s.cold, s.lit, s.seed = cold, lit, seed; s.im = np.zeros((H, W, 3), 'float32'); s.f1, s.f2, s.f3 = noise(3, seed), noise(9, seed + 1), noise(30, seed + 2)
        g = np.zeros((H, W))
        for x, y, r, k in lights: g = np.maximum(g, k * np.clip(1 - np.hypot(xx - x, (yy - y) * 1.25) / r, 0, 1) ** 1.25)
        s.g = g; s.amb = amb
        s.top = 74 + (noise(16, seed + 5)[40] - .5) * 16; s.foot = 146                    # the back wall runs from top to foot
        n = (noise(18, seed + 6) - .5) * 9; s.edge = np.maximum(np.maximum(133 - xx, xx - 507) + n, yy - 306 + n * .8)     # > 0: rock at the sides and in front
        s.floor = (yy >= s.foot) & (s.edge < 0); s.wall = (yy < s.foot) & (yy >= s.top[None, :]) & (xx > 118) & (xx < 522)
    def ink(s, t, m, k=1.0, bias=0.0):          # tone -> colour, by how much light falls there, in a clean dither
        g = s.g * k + bias; t = t + s.amb + g * 1.5; u = np.clip(np.floor(t + .22 + BAY * .56), 0, 6).astype(int); c = s.cold[u]; w = g * 1.35 - .10 > BAY; c = np.where(w[..., None], s.lit[u], c); s.im[m] = c[m]
    def flags(s, cx, cy, base=2.3, seed=0, warp=4.0, asp=1.3, jit=.85, m=None):
        d1, gap, who, ox, oy = plates(cx, cy, s.seed + 11 + seed, jit, asp, warp); t = base + (TN[who] - .5) * 1.4 + (s.f1 - .5) * .9; e = gap < 3
        t = np.where(e & (ox + oy * 1.2 < 0), t + 1.2, np.where(e, t - 1.0, t)); t = np.where(gap < 1.1, .3, t)
        ch = (noise(4, s.seed + 15) > .80) & (TN[who + 7] > .45); t = np.where(ch & (gap > 1.1), t - .8, t); t = np.where(roll(ch, 1, 0) & ~ch & (gap > 1.1), t + .6, t)
        s.ink(t - s.sh(), s.floor if m is None else m)
    def blocks(s, bw, bh, base, m, off=.5, k=1.0, wear=1.0):
        bx, by, b = bricks(bw, bh, s.seed, off); t = base + (TN[b] - .5) * 1.1 + (s.f1 - .5) * .9; t = np.where((by == 1) | (bx == 1), t + 1.2, t); t = np.where((by == bh - 2) | (bx == bw - 1), t - .9, t); t = np.where((by == 0) | (bx == 0), .4, t)
        nk = (TN[b + 5] > 1 - .3 * wear) & (np.hypot(bx - (bw - 3) * (TN[b + 6] > .5), (by - bh + 2) * 1.3) < 3.4); t = np.where(nk, .9, t); s.ink(t - (s.sh() if (m & s.floor).any() else 0), m, k)
    def sh(s): return np.clip(1 - (yy - s.foot) / 11.0, 0, 1) * 1.5 + np.clip(1 + s.edge / 13.0, 0, 1) * 1.5
    def rockface(s, base=2.5, cx=19, cy=13):    # the back wall: broken rock, lit from the front
        d1, gap, who, ox, oy = plates(cx, cy, s.seed + 21, .95, 1.4, 7.0); h = (yy - s.top[None, :]) / np.maximum(1, s.foot - s.top[None, :]); fall = noise(5, s.seed + 22) * .6 + np.abs(noise(11, s.seed + 23) - .5) * 1.6
        t = base + (TN[who + 100] - .5) * 1.7 + (s.f1 - .5) * 1.0 + (fall - .6) * 1.1; e = gap < 3.4; t = np.where(e & (oy < 0), t + 1.5, np.where(e, t - 1.2, t)); t = np.where(gap < 1.1, .2, t); t += np.clip(1 - h * 7, 0, 1) * 1.2 - np.clip((h - .82) * 5, 0, 1) * 1.1; s.ink(t, s.wall, 1.0)
    def columns(s, base=2.2):                    # sides, front and what's behind the wall, as in bake_cinder.py
        d1, gap, who, ox, oy = plates(12, 9, s.seed + 31, .5, 1.15, 0, .5); far = np.where(yy < s.top[None, :], np.maximum(s.top[None, :] - yy, s.edge * .6), s.edge); solid = ~s.floor & ~s.wall & ((far > 0) | (xx <= 118) | (xx >= 522)); hn = noise(24, s.seed + 33)
        order = np.argsort(who.ravel(), kind='stable'); sw = who.ravel()[order]; ids = np.unique(who[solid]); a0 = np.searchsorted(sw, ids); a1 = np.searchsorted(sw, ids, 'right'); cells = []
        for i, a, b in zip(ids, a0, a1):
            p = order[a:b]; py, px = p // W, p % W; my, mx = int(py.mean()), int(px.mean())
            if not solid[my, mx]: continue
            w = max(0.0, far[my, mx]); front = my > 296; h = (3 + min(w, 40) * (.10 if front else .42) + (hn[my, mx] - .5) * 9 * min(1, w / 12) + (TN[i] - .5) * 5 * min(1, w / 8)); cells.append((my, py, px, mx, int(max(2, h)), i, w))
        for my, py, px, mx, h, i, w in sorted(cells, key=lambda c: c[0]):
            bot = {}
            for Y, X in zip(py, px): bot[X] = max(bot.get(X, -1), Y)
            dark = min(3.4, w / 15.0); g = s.g[min(H - 1, my + 4), mx]; xl, xr = min(bot), max(bot)
            def col(t, Y, X):
                q = t + g * 1.6 - dark + s.amb; u = int(np.clip(math.floor(q + .22 + BAY[Y, X] * .56), 0, 6)); return s.lit[u] if g * 1.35 - .10 > BAY[Y, X] else s.cold[u]
            for X, Yb in bot.items():
                f = (X - xl) / max(1, xr - xl)
                for k in range(h):
                    Y = Yb - k
                    if 0 <= Y < H: s.im[Y, X] = col(base - .1 - abs(f - .3) * 2.2 + (s.f1[Y, X] - .5) * .8 - (1 if X in (xl, xr) else 0) + (.5 if k == h - 1 else 0) - max(0, 4 - k) * .25, Y, X)
            for Y, X in zip(py, px):
                if Y - h < 0: continue
                ga = gap[Y, X]; tl = ox[Y, X] + oy[Y, X] < 0; t = base + .5 + (TN[i + 3] - .5) * 1.2 + (s.f1[Y, X] - .5) * .8 + (1.6 if ga < 2.2 and tl else -.9 if ga < 2.2 else 0); s.im[Y - h, X] = col(.3 if ga < .7 and not tl else t, Y, X)
        k = np.clip((np.maximum(s.edge, s.top[None, :] - yy - 4) - 34) / 60.0, 0, 1); k = np.maximum(k, np.clip((yy - 336) / 26.0, 0, 1)); d = k > BAY * .95; s.im[d] = s.im[d] * .28 + np.array((6, 6, 9)) * .72; s.im[k > .97] = (6, 6, 9)
    def way(s, x0=297, x1=343):                  # out, at the front: a cut through the rock with light on the step
        m = (yy >= 300) & (yy < 330) & (xx >= x0) & (xx < x1); f = np.clip((yy - 306) / 24.0, 0, 1); t = 3.2 - f * 3.4 + (s.f1 - .5); st = (yy - 300) % 8; t = np.where(st == 0, t + 1.4, np.where(st == 7, t - 1.6, t)); s.ink(t, m)
        for x, q in ((x0 - 4, 1), (x1, -1)): s.blk(x, 296, 4, 30, 3.0)
    def blk(s, x, y, w, h, t, pal=None):         # one dressed block, lit from the top left
        a = np.full((h, w), float(t)); a += (s.f1[y:y + h, x:x + w] - .5) * .9; a[0] += 1.4; a[:, 0] += .8; a[-1] -= 1.3; a[:, -1] -= .9; g = s.g[y:y + h, x:x + w]; a += g * 1.5 + s.amb; u = np.clip(np.floor(a + .22 + BAY[y:y + h, x:x + w] * .56), 0, 6).astype(int)
        c = (s.cold if pal is None else pal)[u]; wm = (g * 1.35 - .10 > BAY[y:y + h, x:x + w]) & (pal is None); s.im[y:y + h, x:x + w] = np.where(wm[..., None], s.lit[u], c)
    def shade(s, x, y, w, h, k=.5): s.im[y:y + h, x:x + w] *= k
    def stones(s, n, seed, y0=152, y1=300, big=3, keep=None):
        r = np.random.RandomState(seed)
        for _ in range(n):
            x, y = r.randint(136, 504), r.randint(y0, y1)
            if s.edge[y, x] > -5 or (keep is not None and keep(x, y)): continue
            q0 = r.choice([1.6, 2, 2.4, big]); Y, X = yy[y - 4:y + 5, x - 5:x + 6], xx[y - 4:y + 5, x - 5:x + 6]; q = np.hypot((X - x) / (q0 * 1.2), (Y - y) / (q0 * .8)) < 1; u = s.im[y - 4:y + 5, x - 5:x + 6]; u[roll(q, 1, 1) & ~q] *= .5
            t = np.clip(3.3 - (Y - y) * .9 - (X - x) * .4 + s.g[y, x] * 1.5 + s.amb, 1, 6).astype(int); u[q] = (s.lit if s.g[y, x] > .45 else s.cold)[t][q]
    def pool(s, x, y, rx, ry, pal, seed=5):      # still water sunk in the floor, with a wet stone lip
        n = (noise(8, seed) - .5) * .20; d = np.hypot((xx - x) / rx, (yy - y) / ry) + n; lip = (d >= 1) & (d < 1.16); dn = (yy - y) / ry; s.ink(3.0 - dn * 1.6 + (s.f1 - .5) * 1.4, lip); wet = (d >= 1.16) & (d < 1.5) & s.floor; s.im[wet] *= np.where(BAY < 1.75 - d, .74, 1.0)[wet][:, None]
        w = d < 1; t = 1.4 + d * 2.6 + (noise(6, seed + 1) - .5) * 1.1 + np.clip((-dn - .55) * -0.0, 0, 1); t = np.where(w & ~roll(w, 3, 0), .4, t); t = np.where((np.abs((noise(7, seed + 2) + yy * .055) % .5 - .25) < .022), t + 1.3, t); s.im[w] = pal[np.clip(np.floor(t + BAY), 0, 6).astype(int)][w]
    def save(s, name): Image.fromarray(s.im[:360].clip(0, 255).astype('uint8')).save('%s/cave_%s.png' % (OUT, name)); print(name)
def go(n): return ONLY in ('', n)
def beam(r, x, y, w, h, up=False):              # a pit prop
    WOOD = hx('140c0a 2a1a12 45291a 643c22 86562e aa763f cc9c5c'); a = np.full((h, w), 3.0) + (noise(2, 90)[y:y + h, x:x + w] - .5) * .8 + (np.sin((xx if up else yy)[y:y + h, x:x + w] * 2.1) * .35); a += r.g[y:y + h, x:x + w] * 1.4 - .4
    if up: a[:, 0] += 1.0; a[:, -1] -= 1.6
    else: a[0] += 1.2; a[-1] -= 1.8
    r.im[y:y + h, x:x + w] = WOOD[np.clip(np.floor(a + BAY[y:y + h, x:x + w] * .8), 0, 6).astype(int)]
    if up: r.im[y:y + h, x + w:x + w + 3] *= .5
    else: r.im[y + h:y + h + 3, x:x + w] *= .5

# ---- the sea cave: wet slate, tide-worn, lit by its own pool
if go('seacave'):
    WAT = hx('0c2c3c 12465a 1a6878 24909a 40b8ba 80e0d8 d4fff4'); r = Room(hx('070b12 101a24 1c2c38 2c424e 446068 68868a a0bcb8'), hx('08161c 10303a 1c4e58 2f747c 52a0a2 8accc6 d0f4ec'), 101, [(320, 212, 180, .85), (200, 110, 80, .35)], .25)
    r.columns(); r.rockface(2.4); r.flags(26, 13, 2.2, warp=9.0, asp=1.7)
    rip = np.abs(((yy + (noise(22, 7) - .5) * 26 + np.sin(xx / 17.0) * 2) % 9) - 4.5) < .8; m = rip & r.floor & (noise(13, 8) > .52) & (r.edge < -6); r.im[m] = r.im[m] * .72 + r.lit[4] * .28        # sand left in ribs by the tide
    wl = r.wall & (yy > 128 + (noise(9, 9) - .5) * 6); r.im[wl] = r.im[wl] * .70 + np.array((26, 66, 58)) * .30; bar = wl & (noise(2, 10) > .82); r.im[bar] = r.lit[5]                   # tide line, and barnacles
    r.stones(70, 12); r.way(); r.pool(320, 210, 64, 26, WAT); r.save('seacave')
# ---- the cave behind the fall: blue, wet, bright at the mouth
if go('fallcave'):
    r = Room(hx('080a14 121728 1e2740 303d5c 4c5d80 7488a8 b0c4dc'), hx('0c1626 1a3048 2c4e6c 467494 70a0bc a4d0e4 ecfcff'), 202, [(320, 318, 190, 1.0), (450, 180, 60, .35), (160, 170, 60, .30)])
    r.columns(); r.rockface(2.6, 22, 11); r.flags(21, 12, 2.4, warp=7.0, asp=1.5)
    for i, x in enumerate((182, 214, 262, 392, 428, 470)):            # icicles of lime from the lip of the wall
        L = 12 + int(TN[i + 60] * 16)
        for j in range(L):
            w_ = max(1, int((1 - j / L) * 3.4)); y = int(r.top[x]) + 2 + j; r.im[y, x - w_:x + w_] = r.cold[4]; r.im[y, x - w_] = r.cold[6]; r.im[y, x + w_ - 1] = r.cold[2]
    pud = (noise(17, 44) * .8 + noise(6, 45) * .2 > .70) & r.floor & (r.edge < -8); r.im[pud] = r.im[pud] * .45 + np.array((70, 128, 170)) * .55; e = pud & ~roll(pud, 1, 0); r.im[e] = r.cold[1]; gl = pud & (yy % 5 == 2) & (noise(5, 46) > .66); r.im[gl] = (190, 226, 244)
    r.stones(60, 13); r.way(); r.save('fallcave')
# ---- the choir: a drowned hall, arches in the wall and worn paving with a ring for the stone
if go('choir'):
    r = Room(hx('080e10 121c1e 1e3030 304a48 4c6c66 78988c b4ccba'), hx('12100c 2c2618 4c4228 70643c 988a58 c4b680 f0e6b8'), 303, [(320, 186, 130, .95), (200, 116, 60, .45), (490, 160, 60, .30)])
    r.columns(); r.blocks(18, 9, 2.4, r.wall, k=.9)
    for cx in (268, 320, 372, 424):                              # a blind arcade
        a = (np.hypot((xx - cx) / 19.0, (yy - 112) / 22.0) < 1) & (yy < 112) | (np.abs(xx - cx) < 19) & (yy >= 112) & (yy < 146); o = (np.hypot((xx - cx) / 24.0, (yy - 112) / 27.5) < 1) & (yy < 112) | (np.abs(xx - cx) < 24) & (yy >= 112) & (yy < 146)
        rim = o & ~a; an = np.arctan2(yy - 112, xx - cx); v = 3.7 - np.where((np.floor(an * 5) != np.floor(roll(an, 0, 1) * 5)) & (yy < 112), 2.6, 0) - np.where((yy >= 112) & (yy % 9 == 0), 2.4, 0) + (r.f1 - .5); r.ink(v, rim); r.ink(.9 + np.clip((yy - 100) / 40.0, 0, 1) * 1.1 + (r.f1 - .5) * .8 + ((yy // 7 + xx // 13) % 2) * .25, a, .8)
        sh = a & (roll(rim, 3, 0) | roll(rim, 0, 3)); r.im[sh] *= .55
    r.blocks(1000, 5, 3.4, r.wall & (yy > 140))
    r.flags(20, 13, 2.5, asp=1.2, warp=1.5, jit=.45); R = np.hypot(xx - 320, (yy - 190) * 1.5)
    for a, b, n, t in ((56, 74, 28, 3.3), (78, 82, 1, 4.4), (34, 52, 16, 2.6), (30, 33, 1, 4.4)):
        m = (R >= a) & (R < b) & r.floor; th = np.arctan2((yy - 190) * 1.5, xx - 320); u = (th / math.tau * n) % 1.0; k = np.floor(th / math.tau * n).astype(int) % 97; v = t + (TN[k + a * 9] - .5) + (r.f1 - .5) * .9 + np.where(b - R < 2, -.9, 0) + np.where(R - a < 1.6, .9, 0); v = np.where((n > 1) & (u * R * math.tau / n < 1.1), .3, v); r.ink(v - r.sh(), m)
    moss = r.floor & ((noise(12, 61) + np.clip(1 + r.edge / 46.0, 0, 1) * .34) > .88) | r.wall & (noise(7, 62) > .80) & (yy > 122); r.im[moss] = hx('0e1e18 182e24 264430 3a5c3c 54784a 78985c a4bc80')[np.clip(np.floor(1.3 + r.f1 * 2.6 + r.g * 1.5 + BAY * .6), 0, 6).astype(int)][moss]
    r.stones(34, 14, keep=lambda x, y: R[y, x] < 84); r.way(); r.save('choir')
# ---- the hart's hall, under the ruined temple (v2.9): nine niches, a basin under the broken roof, and straw where the deer lie up in winter
if go('hart'):
    r = Room(hx('0a0f0e 141d1b 22302b 384a40 5a6e58 8a9a78 c4cca0'), hx('14140c 2e2c18 504c2a 787442 a49e60 d0c88c f8f2c8'), 909, [(320, 214, 150, 1.0), (320, 120, 210, .42)], .15)
    r.columns(); r.blocks(20, 9, 2.6, r.wall, k=.9)
    for i in range(9):
        cx = 152 + i * 42; a = (np.hypot((xx - cx) / 13.0, (yy - 104) / 13.0) < 1) & (yy < 104) | (np.abs(xx - cx) < 13) & (yy >= 104) & (yy < 129); o = (np.hypot((xx - cx) / 17.0, (yy - 104) / 17.0) < 1) & (yy < 104) | (np.abs(xx - cx) < 17) & (yy >= 104) & (yy < 133)
        rim = o & ~a; an = np.arctan2(yy - 104, xx - cx); r.ink(4.0 - np.where((np.floor(an * 4) != np.floor(roll(an, 0, 1) * 4)) & (yy < 104), 2.6, 0) - np.where((yy == 116) | (yy == 129), 2.2, 0) + np.where(yy == 130, 1.2, 0) + (r.f1 - .5), rim); r.ink(.8 + np.clip((yy - 96) / 33.0, 0, 1) * 1.2 + (r.f1 - .5) * .6, a, .8); r.im[a & (roll(rim, 3, 0) | roll(rim, 0, 3))] *= .5
    r.blocks(1000, 5, 3.4, r.wall & (yy > 140)); r.flags(22, 14, 2.6, asp=1.25, warp=2.0, jit=.5); R = np.hypot(xx - 320, (yy - 214) * 1.5)
    for a, b, n, t in ((62, 82, 20, 3.4), (85, 88, 1, 4.6)):
        m = (R >= a) & (R < b) & r.floor; th = np.arctan2((yy - 214) * 1.5, xx - 320); u = (th / math.tau * n) % 1.0; k = np.floor(th / math.tau * n).astype(int) % 97; v = t + (TN[k + a * 9] - .5) + (r.f1 - .5) * .9 + np.where(b - R < 2, -.9, 0) + np.where(R - a < 1.6, .9, 0); r.ink(np.where((n > 1) & (u * R * math.tau / n < 1.1), .3, v) - r.sh(), m)
    ST = hx('2a1c0c 4a3416 745426 a07a38 c8a254 e6c880 fbeab8')
    for cx, cy, rx, ry in ((196, 250, 44, 20), (446, 244, 46, 22), (440, 176, 28, 11)):      # flattened straw
        q = np.hypot((xx - cx) / rx, (yy - cy) / ry) + (noise(5, 63) - .5) * .5; m = (q < 1) & r.floor; t = 1.8 + q * 2.2 + (noise(2, 64) - .5) * 2.2 + (((xx * 2 + yy * 3) % 11 < 2) * 1.2) - (((xx * 3 - yy * 2) % 13 < 2) * 1.1); r.im[roll(m, 2, 0) & ~m & r.floor] *= .6; r.im[m] = ST[np.clip(np.floor(t + r.g * .8 + BAY * .6), 0, 6).astype(int)][m]
    moss = r.floor & ((noise(12, 61) + np.clip(1 + r.edge / 46.0, 0, 1) * .30) > .92) | r.wall & (noise(7, 62) > .80) & (yy > 126); r.im[moss] = hx('0e1e18 182e24 264430 3a5c3c 54784a 78985c a4bc80')[np.clip(np.floor(1.3 + r.f1 * 2.6 + r.g * 1.5 + BAY * .6), 0, 6).astype(int)][moss]
    r.stones(26, 14, keep=lambda x, y: R[y, x] < 96); r.way(); r.pool(320, 214, 46, 22, hx('0c2430 123c4a 1c5c68 308a8e 5cb8b0 a4e4d4 ecfff6')); r.save('hart')
# ---- the carvers' room: a face of honey-coloured stone, cut in courses, with the dust still on the floor
if go('carvers'):
    r = Room(hx('100b0a 221815 3a2a22 584234 7c6048 a48664 d4b88c'), hx('1a0f0a 38231a 5e4028 8a6440 b88e5c dcb882 fce6b8'), 404, [(320, 190, 190, .85), (260, 120, 70, .45), (320, 310, 70, .8)])
    r.columns(2.0); bx, by, b = bricks(40, 18, 9); r.blocks(40, 18, 2.9, r.wall, off=.4, wear=.4); tool = r.wall & ((xx + yy * 1 + (TN[b] > .5) * 7) % 5 == 0) & (by > 3) & (by < 15) & (bx > 3) & (bx < 37); r.im[tool] *= .84; up = roll(tool, 0, 1) & r.wall & ~tool & (by > 3) & (by < 15); r.im[up] = np.minimum(255, r.im[up] * 1.10)
    out = r.wall & (by < 18) & (TN[b + 31] > .86); r.im[out] *= .38; e = out & ~roll(out, 1, 0); r.im[e] *= .4; e = out & ~roll(out, -1, 0); r.im[e] = r.lit[4]        # where blocks have been taken out
    r.flags(30, 17, 2.5, asp=1.5, warp=3.0, jit=.6); dust = (noise(20, 71) * .6 + noise(6, 72) * .4 + np.clip(1 - np.hypot((xx - 466) / 80.0, (yy - 206) / 40.0), 0, 1) * .3 > .60 + BAY * .05) & r.floor & (r.edge < -4); r.ink(4.0 + (r.f1 - .5) * 1.2 - r.sh() * .6, dust); e = dust & ~roll(dust, 1, 0); r.ink(4.9 + 0 * r.f1, e); e = ~dust & roll(dust, 1, 0) & r.floor; r.im[e] *= .7
    ln = r.floor & (((np.abs(yy - 252) < .6) & (xx > 210) & (xx < 330)) | ((np.abs(xx - 210) < .6) & (yy > 232) & (yy < 252)) | ((np.abs(xx - 330) < .6) & (yy > 232) & (yy < 252)) | (np.abs(np.hypot((xx - 270) / 1.0, (yy - 252) / .7) - 34) < .6) & (yy < 252)) & (noise(2, 73) > .25); r.im[ln] = (186, 86, 64)          # a stone set out in red chalk
    r.stones(90, 15, big=4); r.way(); r.save('carvers')
# ---- the miners' camp: packed earth and boards, propped with timber, and lamplight
if go('camp'):
    r = Room(hx('0c0809 1a1212 2e2020 46322c 644a3c 886852 b49474'), hx('180c08 341c10 5a321a 865026 b67a38 e0a854 ffdc90'), 505, [(188, 112, 110, 1.0), (452, 112, 110, 1.0), (320, 112, 120, 1.0), (320, 230, 150, .5)], .1)
    r.columns(2.1); r.rockface(2.5, 17, 12); ore = r.wall & (noise(4, 80) > .84) & (noise(20, 81) > .5); r.im[ore] = r.lit[5]; e = roll(ore, 1, 0) & ~ore; r.im[e] *= .5
    n1 = noise(5, 82); t = 2.3 + (r.f1 - .5) * 1.5 + (r.f2 - .5) * 1.4 + (n1 > .78) * .7 - (n1 < .16) * .9; r.ink(t - r.sh(), r.floor)
    for i in range(7):                                             # duckboards down the middle, under the rug
        y = 216 + i * 11
        for x in range(212, 428, 54): w = 52 - int(TN[i * 9 + x] * 5); beam(r, x + int(TN[i * 7 + x] * 3), y, w, 9); r.im[y + 4, x + 6] = r.im[y + 4, x + w - 5] = (24, 16, 14)
    for x in (140, 232, 400, 490): beam(r, x, 80, 9, 74, True)
    r.lamps = (188, 320, 452)
    beam(r, 132, 78, 376, 9)
    for x, q in ((149, 1), (241, 1), (400, -1), (490, -1)):
        for k in range(14): beam(r, x + (k if q > 0 else -k - 4), 100 - k, 4, 3)
    for x in r.lamps:                                              # lanterns on the crossbeam
        r.im[87:92, x] = (40, 28, 20); q = r.im[92:102, x - 4:x + 5]; q[:] = (34, 24, 20); q[2:8, 1:8] = (255, 196, 92); q[3:7, 3:6] = (255, 244, 190); q[0, 2:7] = (120, 84, 48); q[9] = (90, 60, 36)
    r.stones(80, 16, keep=lambda x, y: 208 < x < 432 and y > 212); r.way(); r.save('camp')
# ---- the guild vault: a strongroom of great dark blocks, before and after its floor's relaid
for nm, done in (('vault', True), ('vault_b', False)):
    if not go(nm): continue
    r = Room(hx('0b0a0d 18161c 2a262e 403a44 5e5660 847a80 b4a8a6'), hx('180f0a 34221a 583c2a 82603e b08a58 d8b680 fce8b8'), 606, [(235, 126, 100, .85), (405, 126, 100, .85), (320, 220, 190, .55)] if done else [(320, 230, 200, .75)], .15)
    r.columns(2.0); r.blocks(26, 12, 2.6, r.wall, wear=.3 if done else 1.0); r.blocks(1000, 7, 3.6, r.wall & (yy >= 139)); r.blocks(1000, 6, 3.6, r.wall & (yy >= 84) & (yy < 90))
    for x in (188, 268, 356, 436):
        r.blk(x, 90, 16, 49, 3.2); r.blk(x - 2, 90, 20, 6, 3.8); r.blk(x - 2, 133, 20, 6, 3.6); r.shade(x + 16, 96, 3, 37, .55); r.im[98:131, x + 5] *= .7; r.im[98:131, x + 10] *= .7
    if done:
        r.blocks(24, 16, 3.0, r.floor, wear=.2); R = np.maximum(np.abs(xx - 320) / 1.5, np.abs(yy - 228)); bd = r.floor & (R > 44) & (R < 50); r.ink(4.2 + (r.f1 - .5) + np.where(R < 45.5, .8, 0) - np.where(R > 48.5, 1.4, 0), bd); inn = r.floor & (R <= 44); bx, by, b = bricks(12, 12, 0, 0); r.ink(2.4 + ((yy // 12 + xx // 12) % 2) * 1.3 + (r.f1 - .5) * .8 + (by == 1) * .8 - (by == 0) * 1.6 - (bx == 0) * 1.4, inn)
    else:
        r.blocks(24, 16, 2.6, r.floor, wear=1.8); gone = (noise(15, 91) > .56) & r.floor; r.ink(1.9 + (r.f1 - .5) * 1.7 + (r.f2 - .5) * 1.2 - r.sh(), gone); e = gone & ~roll(gone, 1, 0); r.im[e] *= .35; e = gone & roll(~gone, -1, 0); r.ink(4.0 + 0 * r.f1, e & r.floor); r.stones(120, 17, big=4)
    r.way(); r.save(nm)
