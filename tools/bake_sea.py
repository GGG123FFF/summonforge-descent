#!/usr/bin/env python3
"""Bakes the Tidal Cove's water (v2.8), one pixel to two of the world's: art/sea_deep.png, a tile of open sea, and
art/sea_edge.png, what lies between it and the sand, top row at the tide line (twice: the lower one has no foam). world_cove.gd draws the edge in narrow
columns so it follows the shore wherever the tide has it.   python3 -I tools/bake_sea.py project/art"""
import sys, math
import numpy as np
from PIL import Image
OUT = sys.argv[1]
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16.0
def noise(w, h, cx, cy, seed):               # wraps both ways
    r = np.random.RandomState(seed); gw, gh = w // cx, h // cy; q = r.rand(gh, gw); y, x = np.mgrid[0:h, 0:w]; y, x = y / cy, x / cx; i, j = y.astype(int), x.astype(int); u, v = y - i, x - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
    f = lambda a, b: q[(i + a) % gh, (j + b) % gw]
    return (f(0, 0) * (1 - v) + f(0, 1) * v) * (1 - u) + (f(1, 0) * (1 - v) + f(1, 1) * v) * u
def hx(s): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s.split()], 'float32')
DEEP = hx('1c4554 215060 275b6b 2f6878 3c7a88 5a98a2')
W, H = 256, 256; yy, xx = np.mgrid[0:H, 0:W]; bay = B4[yy % 4, xx % 4]
t = 1.1 + (noise(W, H, 32, 16, 1) - .5) * 1.7 + (noise(W, H, 8, 4, 2) - .5) * .8; im = DEEP[np.clip(np.floor(t + bay), 0, 3).astype(int)]
r = np.random.RandomState(5)
def dash(im, x, y, n, c, al=None):
    for k in range(n):
        yk = (y - (1 if n // 4 <= k < n - n // 4 else 0)) % im.shape[0]; im[yk, (x + k) % W, :3] = c
        if al is not None and im.shape[2] == 4: im[yk, (x + k) % W, 3] = al
for _ in range(260): dash(im, r.randint(W), r.randint(H), r.randint(4, 12), DEEP[4] if r.rand() < .3 else DEEP[3])
for _ in range(26): dash(im, r.randint(W), r.randint(H), r.randint(3, 6), DEEP[5])
Image.fromarray(im.clip(0, 255).astype('uint8')).save(OUT + '/sea_deep.png')
E = 116; yy, xx = np.mgrid[0:E, 0:W]; bay = B4[yy % 4, xx % 4]; a = np.zeros((E, W, 4), 'float32')
SH = hx('2f6878 38808a 4a9a98 66b4a6 8cccb4 b8e4cc'); wob = (noise(W, 128, 32, 16, 8)[:E] - .5) * 18 + (noise(W, 128, 8, 8, 9)[:E] - .5) * 5; d = yy + wob
t = np.interp(d, [0, 10, 34, 70, 104], [4.6, 3.7, 2.4, 1.1, 0]) + (noise(W, 128, 8, 4, 10)[:E] - .5) * .9; a[..., :3] = SH[np.clip(np.floor(t + bay), 0, 5).astype(int)]
al = np.interp(d, [0, 14, 40, 60], [105, 135, 205, 255]); a[..., 3] = al; a[..., 3][(np.interp(d, [72, 108], [1, 0]) < bay)] = 0
c1, c2 = noise(W, 128, 16, 8, 12)[:E], noise(W, 128, 16, 8, 13)[:E]; net = (np.abs(c1 - c2) < .035) & (d > 8) & (d < 62) & (bay < np.interp(d, [8, 30, 62], [.9, .7, .1])); a[net, :3] = SH[5]; a[net, 3] = 190                 # light caught on the sand
for _ in range(90):
    y = r.randint(30, E - 4); x = r.randint(W)
    if a[y, x, 3] > 0: dash(a, x, y, r.randint(4, 10), SH[3] if y < 70 else SH[1], 255)
quiet = a.copy()
for lo, k, f in ((0, 3.2, 1.0), (12, 1.6, .72), (25, 1.1, .45)):                                        # three lines of foam, broken
    m0 = lo + (noise(W, 128, 16, 128, 20 + lo)[0] - .5) * 4; th = k * (.55 + noise(W, 128, 8, 128, 30 + lo)[0] * .9); on = (noise(W, 128, 8, 128, 40 + lo)[0] < f + .12)
    for x in range(W):
        if not on[x]: continue
        y0 = max(0, int(m0[x]) if lo else 0)
        for j in range(max(1, int(round(th[x])))): a[y0 + j, x] = (244, 252, 250, 255) if lo == 0 or j == 0 else (196, 232, 226, 230)
a = np.concatenate([a, quiet])      # under it, the same without its foam: for a steep bank, where broken lines would turn to dots
Image.fromarray(a.clip(0, 255).astype('uint8')).save(OUT + '/sea_edge.png'); print('sea ok')
