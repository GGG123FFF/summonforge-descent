#!/usr/bin/env python3
"""Bakes the ground of the Old Mine and the outer lands (v2.8): art/lands.png, a row for each look, one pixel to two of the
world's. In a row: 128x128 of floor and 128x128 of rock from above (both tile without a seam), 128x28 of wall face, then the
rough edges the rock puts out over the floor (16x16 each: left, right, below, four of each, and four corners).
combat.gd's draw_ground2 lays them; LOOKS there has the same order.   python3 -I tools/bake_lands.py project/art [sheet.png]"""
import sys, math
import numpy as np
from PIL import Image
OUT = sys.argv[1]; N = 128; yy, xx = np.mgrid[0:N, 0:N]
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16.0; BAY = B4[yy % 4, xx % 4]; TN = np.random.RandomState(3).rand(100000)
def hx(s): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s.split()], 'float32')
def noise(cell, seed):
    g = N // cell; q = np.random.RandomState(seed).rand(g, g); y, x = yy / cell, xx / cell; i, j = y.astype(int), x.astype(int); u, v = y - i, x - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); f = lambda a, b: q[(i + a) % g, (j + b) % g]
    return (f(0, 0) * (1 - v) + f(0, 1) * v) * (1 - u) + (f(1, 0) * (1 - v) + f(1, 1) * v) * u
def plates(nx, ny, seed, jit=.8, asp=1.0, warp=0.0, row=0.0):
    r = np.random.RandomState(seed); cx, cy = N / nx, N / ny; jx, jy = (r.rand(ny, nx) - .5) * jit * cx, (r.rand(ny, nx) - .5) * jit * cy; X = xx + (noise(8, seed + 1) - .5) * warp; Y = yy + (noise(8, seed + 2) - .5) * warp; ix, iy = (xx // cx).astype(int), (yy // cy).astype(int)
    d1 = np.full((N, N), 1e9); d2 = d1.copy(); who = np.zeros((N, N), int); ox = np.zeros((N, N)); oy = np.zeros((N, N))
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            v, u = iy + dy, ix + dx; vm, um = v % ny, u % nx; ex = X - ((u + .5 + row * (v % 2)) * cx + jx[vm, um]); ey = (Y - ((v + .5) * cy + jy[vm, um])) * asp; d = np.hypot(ex, ey); n = d < d1
            d2 = np.where(n, d1, np.minimum(d2, d)); who = np.where(n, vm * nx + um, who); ox = np.where(n, ex, ox); oy = np.where(n, ey, oy); d1 = np.where(n, d, d1)
    return d1, d2 - d1, who, ox, oy
def pick(p, t): return p[np.clip(np.floor(t + .22 + BAY[:t.shape[0], :t.shape[1]] * .56), 0, 6).astype(int)]
def roll(m, dy, dx): return np.roll(m, (dy, dx), (0, 1))
def slabs(s, nx, ny, base, warp=3.0, asp=1.3, jit=.8, big=1.3):
    d1, gap, who, ox, oy = plates(nx, ny, s, jit, asp, warp); f1 = noise(2, s + 5) * .5 + noise(4, s + 6) * .5; t = base + (TN[who] - .5) * big + (f1 - .5) * 1.0; e = gap < 3; t = np.where(e & (ox + oy * 1.2 < 0), t + 1.1, np.where(e, t - .9, t)); t = np.where(gap < 1.1, .5, t)
    ch = (noise(4, s + 7) > .80) & (TN[who + 7] > .45); t = np.where(ch & (gap > 1.1), t - .7, t); return np.where(roll(ch, 1, 0) & ~ch & (gap > 1.1), t + .5, t)
def dirt(s, base): a, b = noise(4, s) * .55 + noise(2, s + 1) * .45, noise(16, s + 2); p = noise(4, s + 3); return base + (a - .5) * 1.5 + (b - .5) * 1.2 + (p > .84) * .8 - (p < .12) * .8
def courses(s, w, h, base, wear=1.0):
    ry = yy // h; q = ((ry % 2) * w // 2); bx, by = (xx + q) % w, yy % h; b = (ry * 37 + ((xx + q) // w) % (N // w) * 7 + s) % 9999; f1 = noise(2, s + 5) * .5 + noise(4, s + 6) * .5; t = base + (TN[b] - .5) * 1.1 + (f1 - .5) * .9
    t = np.where((by == 1) | (bx == 1), t + 1.1, t); t = np.where((by == h - 2) | (bx == w - 1), t - .9, t); t = np.where((by == 0) | (bx == 0), .5, t); nk = (TN[b + 5] > 1 - .3 * wear) & (np.hypot(bx - w * .8, by - h + 2) < 3.4); return np.where(nk, 1.0, t)
def pebbles(im, pal, n, seed, base=3.2):
    r = np.random.RandomState(seed)
    for _ in range(n):
        x, y, q0 = r.randint(N), r.randint(N), r.choice([1.3, 1.7, 2.2, 2.9])
        for j in range(-3, 5):
            for i in range(-4, 6):
                ins = lambda a, b: math.hypot(a / (q0 * 1.2), b / (q0 * .85)) < 1
                Y, X = (y + j) % N, (x + i) % N
                if ins(i, j): im[Y, X] = pal[int(np.clip(base + 1 - j * .9 - i * .4, 1, 6))]
                elif ins(i - 1, j - 1): im[Y, X] = im[Y, X] * .55
# name: floor ramp, rock ramp, floor maker, extras
L = {}
def look(n, fl, rk, f, face='rock'): L[n] = (hx(fl), hx(rk), f, face)
look('mine1', '15100d 261c17 3b2c23 524033 6c5644 8b7159 ae9474', '0d0a0c 1b1618 2f2627 473a38 625049 846e60 ab957e', lambda s: dirt(s, 2.6))
look('mine2', '1a1a26 2a2b3a 3e4052 565a6c 727788 9499a8 bcc0cc', '0a0814 151128 251e42 3b3062 574888 7c6ab0 aa9cdc', lambda s: slabs(s, 7, 10, 2.7, 4, big=.9))
look('mine3', '1c1211 30201b 4a322a 68493c 886452 a8826a ccaa8c', '0a0607 170c0e 2a1416 442022 643032 8a4840 b46e58', lambda s: slabs(s, 7, 10, 2.6, 4, big=.9))
look('frost', '4a6684 6a8aa8 8eaec8 b0cce0 cee2f0 e6f2fa ffffff', '0e1626 1c2a44 304668 4a688e 6c8eb2 98b8d4 d8ecf8', lambda s: dirt(s, 4.0) * .55 + 1.9)
look('dunes', '6a4422 8e6030 b28242 cea258 e2be78 f0d69a fdecc0', '2a180e 4a2c18 704626 966638 ba8a52 d8b078 f2d8a6', lambda s: 3.4 + np.sin((yy + (noise(16, s) - .5) * 26 + np.sin(xx / 128 * math.tau) * 5) / 128 * math.tau * 14) * .75 + (noise(2, s + 1) - .5) * .9 + (noise(32, s + 2) - .5) * 1.2, 'block')
look('fen', '0f1610 1c281a 2c3d26 3f5434 587044 789058 a0b476', '0a0d0a 151b14 252f20 3a4830 546446 74865e a0b084', lambda s: dirt(s, 2.5))
look('peaks', '22262e 363c46 4e5662 6a7480 8a94a0 acb6c0 d6dee4', '12151c 20252e 343b48 4e5766 6e7888 949eac c6d0da', lambda s: slabs(s, 7, 10, 2.9, 4))
look('quarry', '3a3026 564838 74634c 948264 b4a180 cfbf9e e8dcc0', '1c1610 32281e 4e4030 6e5c46 907c60 b4a080 d8c8a6', lambda s: slabs(s, 7, 10, 3.0, 2, jit=.6), 'block')
rows = []
for k, (n, (F, R, fm, face)) in enumerate(L.items()):
    s = 100 + k * 50; fl = pick(F, fm(s))
    if n == 'mine1': pebbles(fl, R, 60, s, 3.4); r = np.random.RandomState(s)
    if n in ('mine2',): c = (noise(4, s + 20) > .90) & (noise(16, s + 21) > .6); fl[c] = hx('8a7ae0')[0]; e = roll(c, 1, 0) & ~c; fl[e] *= .6
    if n == 'mine3': d = np.abs(noise(16, s + 22) - .5) < .012; fl[d & (noise(8, s + 23) > .45)] = hx('f08a3a')[0]
    if n == 'frost':
        ic = noise(32, s + 24) * .6 + noise(8, s + 25) * .4 > .60; t = 2.2 + (noise(8, s + 26) - .5) * 1.4 + (np.abs(noise(16, s + 27) - .5) < .02) * 2.4; fl[ic] = pick(hx('123250 1e4c74 306a96 4a8cb6 74b0d2 a6d4ea e4f8ff'), t)[ic]; e = ic & ~roll(ic, 2, 0); fl[e] = hx('1e4c74')[0]
    if n == 'dunes':
        st = slabs(s + 9, 6, 9, 3.6, 0, jit=.25); m = noise(32, s + 28) * .65 + noise(8, s + 29) * .35 > .60; fl[m] = pick(hx('4a2c18 704626 966638 ba8a52 d0a468 e0ba80 f2d8a6'), st)[m]; e = ~m & roll(m, 1, 0); fl[e] *= .8
    if n == 'fen':
        w = noise(32, s + 30) * .6 + noise(8, s + 31) * .4 > .63; fl[w] = pick(hx('0c1c1c 12282a 1a3a3a 24504c 36685e 548474 88ae98'), 1.8 + (noise(8, s + 32) - .5) * 1.6 + ((yy % 7 == 3) & (noise(4, s + 33) > .62)) * 2.2)[w]; e = w & ~roll(w, 1, 0); fl[e] = hx('081212')[0]; r = np.random.RandomState(s)
        for _ in range(130):
            x, y = r.randint(N), r.randint(N)
            if not w[y, x]:
                for a, h in ((-1, 3), (0, 5), (1, 3)):
                    for q in range(h): fl[(y - q) % N, (x + a) % N] = F[4 if q > h // 2 else 3]
    if n == 'peaks': sn = noise(32, s + 34) * .6 + noise(4, s + 35) * .4 > .57; fl[sn] = pick(hx('8ca0bc a8bcd4 c4d4e6 dce8f4 ecf4fc ffffff ffffff'), 3 + (noise(4, s + 36) - .5) * 2)[sn]; e = sn & ~roll(sn, -1, 0); fl[e] = hx('a8bcd4')[0]
    if n == 'quarry': pebbles(fl, F, 50, s, 3.8); d = noise(32, s + 37) * .5 + noise(4, s + 38) * .5 > .60; fl[d] = fl[d] * .5 + F[5] * .5
    if n in ('mine2', 'mine3', 'peaks'): pebbles(fl, R, 34, s + 3, 3.0)
    # rock from above: columns, small and lit from the top left; kept darker than the floor so the way is plain
    d1, gap, who, ox, oy = plates(11, 14, s + 40, .5, 1.15, 0, .5 if False else 0); t = 1.5 + (TN[who + 50] - .5) * 1.5 + (noise(4, s + 41) - .5) * .8; e = gap < 2.2; tl = ox + oy < 0; t = np.where(e & tl, t + 1.4, np.where(e, t - .8, t)); t = np.where((gap < .8) & ~tl, 0, t); tp = pick(R, t)
    if n in ('frost', 'peaks'): c = noise(16, s + 42) * .7 + noise(4, s + 43) * .3 > .70; tp[c] = pick(hx('5a7494 6e88a8 8aa2be a4bad2 bccee2 d4e2f0 e8f2fa'), 2.6 + (noise(4, s + 44) - .5) * 1.6)[c]; e = c & ~roll(c, -1, 0); tp[e] = hx('5a7494')[0]
    # the face
    H = 28; fy = np.arange(H)[:, None]
    if face == 'block': t = courses(s + 60, 16, 9, 3.0)[:H]
    else:
        d1, gap, who, ox, oy = plates(10, 12, s + 60, .9, 1.2, 5); t = 2.9 + (TN[who + 200] - .5) * 1.6 + (noise(4, s + 61) - .5) * 1.0; e = gap < 2.8; t = np.where(e & (oy < 0), t + 1.3, np.where(e, t - 1.1, t)); t = np.where(gap < 1.0, .4, t); t = t[:H]
    t = t + np.clip(1 - fy / 3.0, 0, 1) * 1.6 - np.clip((fy - 19) / 9.0, 0, 1) * 1.5; fc = pick(R, t)
    if n in ('frost', 'peaks'): d_ = (3 + noise(8, s + 62)[0] * 5); m = fy < d_[None, :]; fc[m] = np.where((fy >= d_[None, :] - 1.2)[..., None], hx('a8bcd4')[0], hx('f0f6fd')[0])[m]
    if n == 'fen': d_ = 2 + noise(4, s + 62)[0] * 11; m = fy < d_[None, :]; fc[m] = pick(F, np.broadcast_to(3.6 - fy * .12, (H, N)) + (noise(2, s + 63)[:H] - .5) * 2)[m]
    # what the rock puts out over the floor
    ed = []; r = np.random.RandomState(s + 80)
    def rough(side, sd):
        a = np.zeros((16, 16, 4), 'float32'); rr = np.random.RandomState(sd); ks = np.interp(np.arange(16), [0, 4, 8, 12, 15], [2.6, *(rr.rand(3) * 4 + 1.6), 2.6])
        for v in range(16):
            for u in range(int(ks[v])):
                dd = u / ks[v]; tt = 2.6 - dd * 1.6 + (rr.rand() - .5) * 1.1 + (1.0 if u == int(ks[v]) - 1 and side == 'l' else 0); Y, X = {'l': (v, u), 'r': (v, 15 - u), 'b': (15 - u, v)}[side]; a[Y, X] = (*R[int(np.clip(tt, 0, 6))], 255)
            u = int(ks[v]); Y, X = {'l': (v, u), 'r': (v, 15 - u), 'b': (15 - u, v)}[side]; a[Y, X] = (0, 0, 0, 120) if side != 'b' else (*R[5], 255)
        return a
    for side in 'lrb': ed += [rough(side, s + 80 + i * 7 + ord(side)) for i in range(4)]
    for cx, cy in ((0, 0), (15, 0), (0, 15), (15, 15)):
        a = np.zeros((16, 16, 4), 'float32')
        for v in range(16):
            for u in range(16):
                q = math.hypot(u - cx, v - cy) + (r.rand() - .5) * .9
                if q < 4.4: a[v, u] = (*R[int(np.clip(3.4 - q * .5 + (r.rand() - .5), 0, 6))], 255)
                elif q < 5.4: a[v, u] = (0, 0, 0, 120)
        ed.append(a)
    row = np.zeros((N, 256 + 128 + 128, 4), 'float32'); row[:, :128, :3] = fl; row[:, 128:256, :3] = tp; row[:, :256, 3] = 255; row[:H, 256:384, :3] = fc; row[:H, 256:384, 3] = 255
    for i, a in enumerate(ed): row[(i // 8) * 16:(i // 8) * 16 + 16, 384 + (i % 8) * 16:384 + (i % 8) * 16 + 16] = a
    rows.append(row)
im = Image.fromarray(np.concatenate(rows).clip(0, 255).astype('uint8')); im.save(OUT + '/lands.png'); print(im.size)
if len(sys.argv) > 2: g = Image.new('RGB', im.size, (90, 90, 90)); g.paste(im, (0, 0), im); g.resize((im.width * 2, im.height * 2), 0).save(sys.argv[2])
