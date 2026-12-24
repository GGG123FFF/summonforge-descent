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
# ---- the Descent's eight realms (v3.6): art/descent.png, the same rows, and 128 more to the right: a carved seal (64x64) and six
# bits of litter for the corners (32x24). Floors are kept quiet so foes stand out on them. Order: dg_key() in combat.gd
def tiles(s, w, base, big=.5, wear=1.0): return courses(s, w, w, base, wear * .5) * .62 + (base * .38) + (noise(32, s + 9) - .5) * big
D = L; L = {}
look('st', '17100d 2a1f1a 41332b 5a4a3e 746253 907d6b b4a18c', '0e0807 1f1210 37201b 543228 74493a 966553 bd8c74', lambda s: slabs(s, 8, 8, 2.75, 1.5, 1.0, .30, .7), 'block')
look('dr', '07181c 0f2a30 1a4048 285a62 3c7880 5c9aa0 90c6c6', '061014 0d2026 17363e 24525c 367480 5499a4 8cc8cc', lambda s: tiles(s, 16, 2.7), 'block')
look('ro', '0f0f0a 1c1c12 2d2c1c 423f29 5a553a 787150 9c9470', '0b0709 1a1012 2e1d20 47302f 654642 87625a ae897c', lambda s: dirt(s, 2.6))
look('em', '0d0a10 1a151d 2a232d 3d343f 534855 6e6270 928694', '09060a 150f16 251b27 3a2c3c 544256 725c74 98809a', lambda s: slabs(s, 7, 8, 2.6, 4, 1.2, .8, .7))
look('ic', '0e2036 1b3450 2c4e6e 426a8c 5f8aac 88b0cc bcd8ea', '0b1730 172b4c 28466e 3e6692 5d8ab6 8ab2d6 c4e0f4', lambda s: slabs(s, 5, 6, 3.0, 6, 1.2, .9, .5))
look('sg', '08201c 12342c 1f4c40 2f6856 47856e 6ca68c a0ccb0', '06131a 0e252e 1a3f48 2a5c64 3f7d82 62a2a2 9cd0c8', lambda s: dirt(s, 2.7) * .75 + .65)
look('ar', '0b0b1e 14153a 1f2156 2d3074 404594 5c64b4 8a94d8', '09081a 131132 211e50 332f74 4c479a 6e6abf 9f9ce4', lambda s: tiles(s, 32, 2.5, .3, .2), 'block')
look('ec', '08060e 120e1c 1e182d 2e2542 41365a 5a4c78 7e6e9e', '07050e 120c20 211638 352456 4f387a 7052a4 a080d0', lambda s: slabs(s, 6, 7, 2.6, 6, 1.2, .9, .6))
def line(n, w):          # where a noise crosses its middle, as a line w pixels each way (thin where it runs flat, so it never blots)
    gy, gx = (roll(n, -1, 0) - roll(n, 1, 0)) / 2, (roll(n, 0, -1) - roll(n, 0, 1)) / 2; return np.abs(n - .5) < np.hypot(gy, gx) * w
def extras(n, fl, F, R, s):
    r = np.random.RandomState(s + 5); V = lambda c, sd, at: line(noise(c, sd), at)
    if n == 'st': m = V(32, s + 11, .5) & (noise(16, s + 12) > .55); fl[m] = F[1]; e = roll(m, 1, 0) & ~m; fl[e] = fl[e] * .5 + F[5] * .5; m = noise(32, s + 13) * .7 + noise(4, s + 14) * .3 > .72; fl[m] *= .9
    if n == 'dr':
        w = noise(32, s + 11) * .65 + noise(8, s + 12) * .35 > .64; fl[w] = pick(hx('04141a 08242c 0e3640 185058 2c7078 58a0a4 a8dcd8'), 2.0 + (noise(8, s + 13) - .5) * 1.4 + ((yy % 9 == 4) & (noise(4, s + 14) > .60)) * 2.4)[w]; e = w & ~roll(w, 1, 0); fl[e] = hx('04141a')[0]; e = ~w & roll(w, 1, 0); fl[e] = F[5]
    if n == 'ro':
        for c, at in ((32, .9), (16, .6)):
            m = V(c, s + 15 + c, at) & (noise(32, s + 16 + c) > .42); fl[m] = hx('4a3226')[0]; e = roll(m, 1, 0) & ~m; fl[e] *= .55; e = m & ~roll(m, 1, 0); fl[e] = hx('6e4e3a')[0]
        g = noise(16, s + 17) * .6 + noise(4, s + 18) * .4 > .66; fl[g] = pick(hx('10180c 1a2814 2a3e1e 3e5a2c 58783e 7c9a58 a8c07e'), 2.2 + (noise(2, s + 19) - .5) * 2.0)[g]
    if n == 'em':
        m = V(32, s + 11, .55) & (noise(32, s + 12) > .50); hot = noise(8, s + 13); g = roll(m, 1, 0) | roll(m, -1, 0) | roll(m, 0, 1) | roll(m, 0, -1); fl[g] = fl[g] * .45 + hx('8a2c14')[0] * .55; fl[m] = np.where((hot > .5)[..., None], hx('ffc05a')[0], hx('ee6a24')[0])[m]; pebbles(fl, R, 70, s + 3, 2.6)
    if n == 'ic':
        m = V(32, s + 11, .5) & (noise(16, s + 12) > .60); fl[m] = F[6]; e = roll(m, 1, 1) & ~m; fl[e] = fl[e] * .6 + F[2] * .4
        c = noise(32, s + 13) * .65 + noise(8, s + 14) * .35 > .66; fl[c] = pick(hx('6f94b4 86a8c4 9cbad2 b2cade c6d8e8 d8e6f0 e8f2f8'), 2.0 + (noise(4, s + 15) - .5) * 1.4)[c] * .62 + fl[c] * .38
    if n == 'sg':
        c = noise(32, s + 11) * .65 + noise(8, s + 12) * .35 < .36; fl[c] = pick(hx('3a4a38 4e6048 667a5a 80946e 9cae86 b6c4a0 d2dcbe'), 1.9 + (noise(2, s + 13) - .5) * 1.4)[c]
        w = noise(32, s + 11) * .65 + noise(8, s + 12) * .35 > .67; fl[w] = pick(hx('031a20 07303a 0c4a54 146a70 2a9090 5cbab0 b0ecdc'), 2.1 + (noise(8, s + 14) - .5) * 1.4 + ((yy % 8 == 3) & (noise(4, s + 15) > .62)) * 2.4)[w]; e = w & ~roll(w, 1, 0); fl[e] = hx('031a20')[0]; pebbles(fl, R, 80, s + 3, 3.2)
    if n == 'ar':
        au = hx('5a4426 8c6c34 c09a4c'); by, bx = yy % 64, xx % 64; m = ((by == 0) | (bx == 0)) & (noise(8, s + 11) > .30); fl[m] = au[1]; dm = np.minimum(bx, 64 - bx) + np.minimum(by, 64 - by); fl[dm == 6] = au[2]; fl[dm < 5] = hx('2d3074')[0]; fl[dm == 0] = au[2]
        for _ in range(80): x, y = r.randint(N), r.randint(N); fl[y, x] = hx('a8b4f0')[0]
    if n == 'ec':
        for _ in range(20):
            x, y, h = r.randint(N), r.randint(N), r.randint(3, 7)
            for v in range(h):
                for u in range(-1, 2):
                    if abs(u) <= (v + 1) // 2: fl[(y - h + v) % N, (x + u) % N] = hx('6a4aa8 9a78dc e0c8ff')[0 if u > 0 else 1 if v > 0 else 2]
            fl[(y) % N, (x + 1) % N] *= .4
    return fl
def face_extras(n, fc, F, R, s, H):
    fy = np.arange(H)[:, None] * np.ones((1, N)); fx = xx[:H]
    if n == 'st': m = (fy < 3); fc[m] = pick(R, np.full((N, N), 4.6) + (noise(4, s + 1) - .5))[:H][m]; m = fy == 3; fc[m] = R[1]
    if n in ('dr', 'sg'): d_ = 2 + noise(8, s + 62)[0] * 9; m = fy < d_[None, :]; fc[m] = pick(hx('0a2414 123a1e 1e5430 307446 4c9660 78b886 aed8ac'), np.broadcast_to(3.4 - fy * .16, (H, N)) + (noise(2, s + 63)[:H] - .5) * 2)[m]
    if n == 'ic':            # ice along the lip, hanging down in points
        d_ = np.full(N, 1.5)
        for q in range(34): x0 = int(TN[s + q] * N); h = 3 + TN[s + q + 60] * 11; w = 1.2 + h * .16; dx = np.abs((np.arange(N) - x0 + N // 2) % N - N // 2); d_ = np.maximum(d_, np.where(dx < w, h * (1 - dx / w), 0))
        m = fy < d_[None, :]; fc[m] = pick(hx('5d8ab6 74a2ca 8ab2d6 a4c8e4 c4e0f4 dceefa f0f8ff'), np.broadcast_to(3.6 - fy * .22, (H, N)))[m]
    if n == 'ro':
        for q in range(16):
            x0 = (q * 8 + int(TN[s + q] * 6)) % N; ln = 8 + int(TN[s + q + 40] * 20)
            for v in range(min(ln, H)):
                x = int(x0 + math.sin(v * .5 + q) * 1.4) % N; fc[v, x] = hx('7a5a44')[0]; fc[v, (x + 1) % N] = hx('4a3226')[0]
        d_ = 1.5 + noise(4, s + 62)[0] * 5; m = fy < d_[None, :]; fc[m] = hx('4a6a34')[0]
    if n == 'em': m = (np.abs(noise(16, s + 64) - .5) < .02)[:H] & (fy > 5); fc[m] = hx('f08030')[0]; e = np.roll(m, 1, 0) & ~m; fc[e] = hx('8a2c14')[0]
    if n == 'ar': m = (fy == 4) | (fy == 7); fc[m] = hx('8c6c34')[0]; m = (fy > 4) & (fy < 7); fc[m] = hx('1f2156')[0]; m = (fy > 4) & (fy < 7) & (fx % 8 < 2); fc[m] = hx('c09a4c')[0]
    if n == 'ec':
        for q in range(11):
            x0 = int(TN[s + q] * N); y0 = H - 2 - int(TN[s + q + 9] * 9); h = 5 + int(TN[s + q + 30] * 8)
            for v in range(h):
                for u in range(-1, 2):
                    if v >= abs(u) * 2 and 0 <= y0 - h + v < H: fc[y0 - h + v, (x0 + u) % N] = hx('5a3a98 9a78dc e0c8ff')[0 if u > 0 else 2 if u < 0 else 1]
    return fc
def seal(n, F, s):
    """what's cut into the floor in the middle of a great hall and where a guardian stands: 192 across, thin lines"""
    Z = 192; out = np.zeros((Z, Z, 4), 'float32'); y, x = np.mgrid[0:Z, 0:Z]; X, Y = (x - Z / 2 + .5) / 3, (y - Z / 2 + .5) / 3; rr = np.hypot(X, Y); an = np.arctan2(Y, X); f_ = lambda k, o=0.: np.abs((an * k / math.tau + o) % 1 - .5) * 2
    ring = lambda r0, w=.34: np.abs(rr - r0) < w
    ink = ring(31, .5) | ring(29.6, .2) | ring(24.5) | ring(11) | ring(9.8, .2)
    ink |= (np.abs(rr - 27) < 1.5) & (f_(48) < .16) & (f_(8) > .22); dd = np.abs(rr - 27) / 1.9 + np.abs(f_(8)) * 4.2 ; ink |= (np.abs(dd - 1) < .22) | (dd < .3)
    mid = (rr > 11) & (rr < 24.5)
    if n == 'st': ink |= mid & (np.abs(f_(8) * rr) < .32 * 8 / math.pi / 2 * .8); q = np.abs(X) + np.abs(Y); ink |= (np.abs(q - 7) < .45) | (q < 3); ink |= ring(17.5, .25)
    if n == 'dr': ink |= mid & ((np.abs(rr - 18 - np.sin(an * 8) * 3.4) < .42) | (np.abs(rr - 18 + np.sin(an * 8) * 3.4) < .25)); ink |= ring(5) | (rr < 1.6)
    if n == 'ro': b_ = np.abs((an * 6 / math.tau + np.sin(rr * .35) * .13) % 1 - .5) * rr * math.tau / 6; ink |= (rr < 24.5) & (rr > 2) & (b_ < .42); b_ = np.abs((an * 12 / math.tau - np.sin(rr * .45) * .2) % 1 - .5) * rr * math.tau / 12; ink |= (rr < 24.5) & (rr > 15) & (b_ < .24)
    if n == 'em': ink |= (rr > 3) & (rr < 24.5) & ((np.abs(rr - 6 - 18 * f_(8)) < .75) | (np.abs(rr - 4 - 14 * f_(8, .5)) < .5)); ink |= rr < 2.6
    if n == 'ic':
        ink |= (rr < 24.5) & (f_(6) * rr * math.pi / 6 < .36)
        for a0 in (13, 17, 21): ink |= mid & (np.abs(rr - a0 - f_(6) * rr * math.pi / 6 * 1.1) < .42) & (f_(6) * rr * math.pi / 6 < 3.4)
        ink |= (rr < 9) & (np.abs(rr - 5 - f_(6) * 2) < .4)
    if n == 'sg': sp = (np.log(np.maximum(rr, 1)) * 1.9 - an / math.tau) % 1; ink |= (rr > 2) & (rr < 24.5) & ((np.abs(sp - .5) < .035) | (np.abs(sp - .62) < .015)); ink &= ~(ring(11) | ring(9.8, .2))
    if n == 'ar':
        for th in (0, math.pi / 4): U, W = X * math.cos(th) + Y * math.sin(th), Y * math.cos(th) - X * math.sin(th); ink |= (rr < 24.5) & (np.abs(np.maximum(np.abs(U), np.abs(W)) - 17.1) < .36)
        ink |= (rr < 9) & (np.abs(rr - 9 * f_(4) ** .6) < .5); ink |= ring(20.2, .2) & (f_(32) < .5)
    if n == 'ec':
        for a0, k_ in ((13.4, 3), (15.8, 5), (18.2, 3), (20.6, 5), (22.6, 7)): ink |= ring(a0, .3) & (f_(k_, a0 * .13) > .3)
        e_ = 4.6 - np.abs(X) * .62; ink |= (np.abs(np.abs(Y) - e_) < .5) & (np.abs(X) < 7.6); ink |= rr < 1.9
    lost = np.tile(noise(8, s + 70), (2, 2))[:Z, :Z] > .80; ink &= ~lost; dn_ = np.roll(ink, 1, 0) & ~ink
    HOT = {'em': 'c8501e', 'ar': 'c09a4c', 'ec': '9a78dc', 'ic': 'c4e0f4', 'dr': '5c9aa0', 'sg': '6ca68c', 'ro': '7a8a4a'}.get(n); c = hx(HOT)[0] if HOT else F[1]
    out[rr < 31.5] = (*F[1], 60); out[(rr < 24.5) & (rr > 11)] = (*F[1], 30); out[dn_] = (*(F[0] if HOT else F[5]), 150); out[ink] = (*c, 235); return out
def cut(n, R, s):
    """what's lying in the corners"""
    out = np.zeros((N, 64, 4), 'float32')
    r = np.random.RandomState(s + 71)
    for k in range(6):                       # rubble, twice; then the realm's own, four times
        ox, oy = (k % 2) * 32, (k // 2) * 24; a = np.zeros((24, 32, 4), 'float32')
        def blob(cx, cy, rx, ry, pal, base):
            for v in range(int(cy - ry) - 1, int(cy + ry) + 3):
                for u in range(int(cx - rx) - 1, int(cx + rx) + 3):
                    if 0 <= v < 24 and 0 <= u < 32:
                        q = math.hypot((u - cx) / rx, (v - cy) / ry)
                        if q < 1: a[v, u] = (*pal[int(np.clip(base + 1.4 - (v - cy) / ry * 1.6 - (u - cx) / rx * .8 - (q > .78) * 1.2, 0, 6))], 255)
                        elif math.hypot((u - cx - 1) / rx, (v - cy - 1.4) / ry) < 1 and a[v, u, 3] == 0: a[v, u] = (0, 0, 0, 100)
        if k < 2 or n in ('st',):
            for q in range(9): blob(4 + r.rand() * 24, 7 + r.rand() * 12, 1.2 + r.rand() * 2.8, 1 + r.rand() * 2, R, 3.0)
        elif n in ('ro', 'dr', 'sg'):
            P_ = hx({'ro': '16240e 263a18 3a5626 547638 749a50 9cbc74 c8dca4', 'dr': '0a2a1c 14442c 24643e 3a8656 5caa76 8accA0 c4ecc8', 'sg': '3a1420 641c34 943050 c4506c e07c8c f4acb0 ffdcd8'}[n])
            for q in range(7):
                bx_, by_ = 4 + r.rand() * 24, 12 + r.rand() * 10; h = 5 + r.randint(9); c_ = r.randint(3)
                for v in range(h):
                    x_ = int(bx_ + math.sin(v * .5 + q) * 1.6); y_ = int(by_ - v)
                    if 0 <= y_ < 24 and 0 <= x_ < 31: a[y_, x_] = (*P_[min(6, 2 + c_ + v // 4)], 255); a[y_, x_ + 1] = (*P_[1 + c_], 255)
        elif n in ('ic', 'ec', 'em', 'ar'):
            P_ = hx({'ic': '1c3c64 3a6a9a 6aa0cc 9cc8e8 c4e2f6 e6f4fc ffffff', 'ec': '24123e 42246c 6a40a4 9668d4 bc94f0 dcc0ff f8ecff', 'em': '180a0a 34140e 6a2412 b0401a ec7228 ffae4c ffe4a0', 'ar': '141232 28265c 44408e 6a66c0 9a98e4 c8c8fa f0f0ff'}[n])
            for q in range(6):
                bx_, by_ = 5 + r.rand() * 22, 13 + r.rand() * 9; h = 4 + r.randint(11); tilt = (r.rand() - .5) * .7; wd = 1 + h // 5
                for v in range(h):
                    for u in range(-wd, wd + 1):
                        if abs(u) <= wd * min(1, (h - v) / (h * .45)):
                            x_, y_ = int(bx_ + u + tilt * v), int(by_ - v)
                            if 0 <= y_ < 24 and 0 <= x_ < 32: a[y_, x_] = (*P_[int(np.clip(4 - u * 1.6 + v / h * 1.4, 0, 6))], 255)
        out[oy:oy + 24, ox:ox + 32] = a
    return out
def ground(n, fl, F, R, s, q):      # what lies on the mine's and the lands' floors (q: how many times the ground)
    if n == 'mine1': pebbles(fl, R, 60 * q, s, 3.4); r = np.random.RandomState(s)
    if n in ('mine2',): c = (noise(4, s + 20) > .90) & (noise(16, s + 21) > .6); fl[c] = hx('8a7ae0')[0]; e = roll(c, 1, 0) & ~c; fl[e] *= .6
    if n == 'mine3': d = np.abs(noise(16, s + 22) - .5) < .012; fl[d & (noise(8, s + 23) > .45)] = hx('f08a3a')[0]
    if n == 'frost':
        ic = noise(32, s + 24) * .6 + noise(8, s + 25) * .4 > .60; t = 2.2 + (noise(8, s + 26) - .5) * 1.4 + (np.abs(noise(16, s + 27) - .5) < .02) * 2.4; fl[ic] = pick(hx('123250 1e4c74 306a96 4a8cb6 74b0d2 a6d4ea e4f8ff'), t)[ic]; e = ic & ~roll(ic, 2, 0); fl[e] = hx('1e4c74')[0]
    if n == 'dunes':
        st = slabs(s + 9, 6 * N // 128, 9 * N // 128, 3.6, 0, jit=.25); m = noise(32, s + 28) * .65 + noise(8, s + 29) * .35 > .60; fl[m] = pick(hx('4a2c18 704626 966638 ba8a52 d0a468 e0ba80 f2d8a6'), st)[m]; e = ~m & roll(m, 1, 0); fl[e] *= .8
    if n == 'fen':
        w = noise(32, s + 30) * .6 + noise(8, s + 31) * .4 > .63; fl[w] = pick(hx('0c1c1c 12282a 1a3a3a 24504c 36685e 548474 88ae98'), 1.8 + (noise(8, s + 32) - .5) * 1.6 + ((yy % 7 == 3) & (noise(4, s + 33) > .62)) * 2.2)[w]; e = w & ~roll(w, 1, 0); fl[e] = hx('081212')[0]; r = np.random.RandomState(s)
        for _ in range(130 * q):
            x, y = r.randint(N), r.randint(N)
            if not w[y, x]:
                for a, h in ((-1, 3), (0, 5), (1, 3)):
                    for v in range(h): fl[(y - v) % N, (x + a) % N] = F[4 if v > h // 2 else 3]
    if n == 'peaks': sn = noise(32, s + 34) * .6 + noise(4, s + 35) * .4 > .57; fl[sn] = pick(hx('8ca0bc a8bcd4 c4d4e6 dce8f4 ecf4fc ffffff ffffff'), 3 + (noise(4, s + 36) - .5) * 2)[sn]; e = sn & ~roll(sn, -1, 0); fl[e] = hx('a8bcd4')[0]
    if n == 'quarry': pebbles(fl, F, 50 * q, s, 3.8); d = noise(32, s + 37) * .5 + noise(4, s + 38) * .5 > .60; fl[d] = fl[d] * .5 + F[5] * .5
    if n in ('mine2', 'mine3', 'peaks'): pebbles(fl, R, 34 * q, s + 3, 3.0)
    return fl
def bake(L, fname, s0, more):
    rows = []
    for k, (n, (F, R, fm, face)) in enumerate(L.items()):
        s = s0 + k * 50; fl = pick(F, fm(s))
        fl = ground(n, fl, F, R, s, 1)
        # rock from above: columns, small and lit from the top left; kept darker than the floor so the way is plain
        d1, gap, who, ox, oy = plates(11, 14, s + 40, .5, 1.15, 0, .5 if False else 0); t = 1.5 + (TN[who + 50] - .5) * 1.5 + (noise(4, s + 41) - .5) * .8; e = gap < 2.2; tl = ox + oy < 0; t = np.where(e & tl, t + 1.4, np.where(e, t - .8, t)); t = np.where((gap < .8) & ~tl, 0, t); tp = pick(R, t)
        # the face
        H = 28; fy = np.arange(H)[:, None]
        if face == 'block': t = courses(s + 60, 16, 9, 3.0)[:H]
        else:
            d1, gap, who, ox, oy = plates(10, 12, s + 60, .9, 1.2, 5); t = 2.9 + (TN[who + 200] - .5) * 1.6 + (noise(4, s + 61) - .5) * 1.0; e = gap < 2.8; t = np.where(e & (oy < 0), t + 1.3, np.where(e, t - 1.1, t)); t = np.where(gap < 1.0, .4, t); t = t[:H]
        t = t + np.clip(1 - fy / 3.0, 0, 1) * 1.6 - np.clip((fy - 19) / 9.0, 0, 1) * 1.5; fc = pick(R, t)
        if n in ('frost', 'peaks'): d_ = (3 + noise(8, s + 62)[0] * 5); m = fy < d_[None, :]; fc[m] = np.where((fy >= d_[None, :] - 1.2)[..., None], hx('a8bcd4')[0], hx('f0f6fd')[0])[m]
        if n == 'fen': d_ = 2 + noise(4, s + 62)[0] * 11; m = fy < d_[None, :]; fc[m] = pick(F, np.broadcast_to(3.6 - fy * .12, (H, N)) + (noise(2, s + 63)[:H] - .5) * 2)[m]
        if more: fc = face_extras(n, fc, F, R, s, H)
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

        if more: rows[-1] = np.concatenate([rows[-1][:, 128:], cut(n, R, s)], 1)      # (no floor here: it comes after, and bigger)
    im = Image.fromarray(np.concatenate(rows).clip(0, 255).astype('uint8')); im.save(OUT + '/' + fname); print(fname, im.size)
    if len(sys.argv) > 2: g = Image.new('RGB', im.size, (90, 90, 90)); g.paste(im, (0, 0), im); g.resize((im.width * 2, im.height * 2), 0).save(sys.argv[2] + '/' + fname)
bake(D, 'lands.png', 100, False)
bake(L, 'descent.png', 900, True)
# the realms' floors, 256x256 each (so nothing comes round again inside a room), two to a row from x 448, and their seals beside them from 960
N = 256; yy, xx = np.mgrid[0:N, 0:N]; BAY = B4[yy % 4, xx % 4]; sheet = np.zeros((1024, 512 + 384, 4), 'float32')
BIG = {'st': lambda s: slabs(s, 16, 16, 2.75, 1.5, 1.0, .30, .7), 'em': lambda s: slabs(s, 14, 16, 2.6, 4, 1.2, .8, .7), 'ic': lambda s: slabs(s, 10, 12, 3.0, 6, 1.2, .9, .5), 'ec': lambda s: slabs(s, 12, 14, 2.6, 6, 1.2, .9, .6)}
for k, (n, (F, R, fm, face)) in enumerate(L.items()):
    s = 900 + k * 50; y, x = k // 2 * 256, k % 2 * 256; sheet[y:y + 256, x:x + 256, :3] = extras(n, pick(F, BIG.get(n, fm)(s)), F, R, s); sheet[y:y + 256, x:x + 256, 3] = 255
    y, x = k // 2 * 192, 512 + k % 2 * 192; sheet[y:y + 192, x:x + 192] = seal(n, F, s)
im = Image.fromarray(np.concatenate([np.asarray(Image.open(OUT + '/descent.png').convert('RGBA')), sheet.clip(0, 255).astype('uint8')], 1)); im.save(OUT + '/descent.png'); print('descent.png', im.size)      # (one sheet, so it all goes to the screen in one go)
if len(sys.argv) > 2: g = Image.new('RGB', im.size, (60, 56, 60)); g.paste(im, (0, 0), im); g.resize((im.width * 2, im.height * 2), 0).save(sys.argv[2] + '/descent.png')
# and the mine's and the lands', the same way, from x 512 of lands.png (v3.6.1)
sheet = np.zeros((1024, 512, 4), 'float32'); sheet[..., 3] = 255
BIG = {'mine2': lambda s: slabs(s, 14, 20, 2.7, 4, big=.9), 'mine3': lambda s: slabs(s, 14, 20, 2.6, 4, big=.9), 'peaks': lambda s: slabs(s, 14, 20, 2.9, 4), 'quarry': lambda s: slabs(s, 14, 20, 3.0, 2, jit=.6)}
for k, (n, (F, R, fm, face)) in enumerate(D.items()):
    s = 100 + k * 50; y, x = k // 2 * 256, k % 2 * 256; sheet[y:y + 256, x:x + 256, :3] = ground(n, pick(F, BIG.get(n, fm)(s)), F, R, s, 3)
im = Image.fromarray(np.concatenate([np.asarray(Image.open(OUT + '/lands.png').convert('RGBA')), sheet.clip(0, 255).astype('uint8')], 1)); im.save(OUT + '/lands.png'); print('lands.png', im.size)
if len(sys.argv) > 2: im.convert('RGB').resize((im.width, im.height), 0).save(sys.argv[2] + '/lands.png')
