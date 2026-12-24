#!/usr/bin/env python3
"""Bakes the pictures for the things a shop sells that nothing in the art packs shows (v3.6): art/things.png, 24x24 each, and their
rects in art/atlas.json.   python3 -I tools/bake_icons.py project/art [sheet.png]"""
import sys, json, math
import numpy as np
from PIL import Image, ImageDraw
OUT = sys.argv[1]; Z = 24; yy, xx = np.mgrid[0:Z, 0:Z]
def hx(s): return [tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in s.split()]
def poly(p):
    im = Image.new('L', (Z, Z)); ImageDraw.Draw(im).polygon([tuple(q) for q in p], fill=255); return np.asarray(im) > 0
def oval(cx, cy, rx, ry): return ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1
class Pic:
    def __init__(s): s.a = np.zeros((Z, Z, 4), 'uint8')
    def fill(s, m, ramp, lx=-.6, ly=-.8, k=1.0, base=None):      # shaded from the top left, within the shape's own box
        R = hx(ramp); y, x = np.nonzero(m); cy, cx = y.mean(), x.mean(); h, w = max(1, np.ptp(y)) / 2, max(1, np.ptp(x)) / 2
        for v, u in zip(y, x): t = ((u - cx) / w * lx + (v - cy) / h * ly) * k; s.a[v, u] = (*R[int(np.clip(round((len(R) - 1) * (.5 + t * .42)) if base is None else base, 0, len(R) - 1))], 255)
        return s
    def px(s, pts, c):
        for x, y in pts:
            if 0 <= x < Z and 0 <= y < Z: s.a[y, x] = (*hx(c)[0], 255)
        return s
    def line(s, p, c, w=1):
        im = Image.new('L', (Z, Z)); ImageDraw.Draw(im).line([tuple(q) for q in p], fill=255, width=w); s.a[(np.asarray(im) > 0)] = (*hx(c)[0], 255); return s
    def ink(s, c='1a1014'):
        m = s.a[..., 3] > 0; e = np.zeros_like(m)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): e |= np.roll(m, (dy, dx), (0, 1))
        s.a[e & ~m] = (*hx(c)[0], 255); return s
JUTE = '6a4a2c 8a6438 a8804a c49c60 dcba80'
def sack(mark, ramp=JUTE):
    p = Pic(); body = poly([(5, 9), (18, 9), (20, 14), (20, 20), (17, 22), (6, 22), (3, 20), (3, 14)]); p.fill(body, ramp); p.fill(poly([(7, 4), (10, 3), (13, 4), (16, 3), (17, 6), (15, 8), (8, 8), (6, 6)]), ramp)
    p.line([(7, 9), (16, 9)], '5a2a24', 1); p.px([(17, 10), (17, 11)], '5a2a24'); lo, mid, hi = hx(mark)
    leaf = (np.abs((xx - 11.5) + (yy - 15.5)) < 5.2) & (np.abs((xx - 11.5) - (yy - 15.5)) < 3.4 - np.abs((xx - 11.5) + (yy - 15.5)) * .35)
    for v, u in zip(*np.nonzero(leaf)): p.a[v, u] = (*(hi if (u - 11.5) - (v - 15.5) < -.4 and v < 16 else mid), 255)
    for t in range(-4, 5): p.a[15 - t if 0 <= 15 - t < Z else 0, 12 + t] = (*lo, 255) if leaf[15 - t, 12 + t] else p.a[15 - t, 12 + t]
    return p.ink()
def crab():
    p = Pic(); W = '5a3a22 7a5230 9c7040 bc9054 d8b278'; p.fill(poly([(3, 12), (6, 7), (17, 7), (20, 12), (20, 20), (3, 20)]), W)
    for x in range(4, 20, 3): p.line([(x, 9 if 5 < x < 18 else 12), (x, 19)], '4a2e1c')
    for y in (11, 15, 19): p.line([(3, y), (20, y)], '6e4a2c')
    p.fill(oval(11.5, 14, 4, 3.4), '1c1210 241814 2c1e18'); p.line([(8, 7), (9, 3), (14, 3), (15, 7)], 'c8b48c'); p.px([(6, 5), (5, 4), (4, 4)], 'c8b48c'); p.fill(oval(3.5, 5, 2, 2), 'a02a24 d0443a f07860'); return p.ink()
def geode():
    p = Pic(); p.fill(oval(11.5, 13, 9, 8), '34303a 4a4652 625e6c 7e7a8a a09cac'); m = oval(12.5, 14, 5.6, 4.6); p.fill(m, '2c1448 50287c 7c48b4 a878e0 dcbcff', k=1.3); p.line([(9, 16), (12, 11)], 'e8d4ff'); p.line([(14, 17), (16, 13)], 'c49cf0'); p.px([(11, 14), (14, 12), (10, 13), (15, 16)], 'ffffff'); p.px([(5, 9), (7, 7), (15, 7), (4, 15), (18, 18)], '34303a'); return p.ink()
def ore():
    p = Pic(); p.fill(poly([(4, 13), (7, 7), (13, 5), (18, 8), (20, 14), (17, 20), (8, 21), (4, 18)]), '3a4252 525c70 6e7a90 909cb0 b8c4d4')
    p.line([(13, 5), (11, 11), (4, 13)], 'c8d4e2'); p.line([(11, 11), (17, 13), (20, 14)], '4a5468'); p.line([(17, 13), (15, 20)], '4a5468')
    for x, y in ((8, 15), (9, 15), (8, 16), (13, 9), (14, 9), (14, 10), (13, 16), (12, 17), (13, 17), (17, 10), (6, 11)): p.px([(x, y)], 'e8a04a')
    p.px([(8, 15), (13, 9), (13, 16)], 'ffd890'); return p.ink()
def whet():
    p = Pic(); p.fill(poly([(3, 15), (15, 6), (20, 9), (8, 19)]), '6a7078 8a9098 a8aeb6 c4cad0 dde2e6'); p.fill(poly([(3, 15), (8, 19), (8, 22), (3, 18)]), '4a5058 5c626a'); p.fill(poly([(8, 19), (20, 9), (20, 12), (8, 22)]), '585e66 6e747c')
    p.line([(7, 15), (15, 9)], 'f0f4f6'); p.px([(18, 4), (19, 3), (17, 3), (18, 2), (21, 5), (15, 3)], 'ffe08a'); return p.ink()
def plates():
    p = Pic(); S = '3e4858 5a6678 7c8a9c a4b2c2 d2dce6'; p.fill(poly([(4, 5), (8, 4), (11, 7), (15, 4), (19, 5), (19, 13), (16, 20), (11, 22), (7, 20), (4, 13)]), S); p.line([(11, 8), (11, 21)], '4a5668'); p.line([(12, 8), (12, 21)], 'd2dce6'); p.line([(5, 14), (18, 14)], '4a5668')
    for x, y in ((6, 7), (17, 7), (6, 12), (17, 12), (8, 18), (15, 18)): p.px([(x, y)], 'ffd890')
    return p.ink()
def pack():
    p = Pic(); L = '4a2a1c 6c4028 8e5a38 b07a4c d0a070'; p.fill(poly([(5, 8), (8, 5), (15, 5), (18, 8), (19, 20), (17, 22), (6, 22), (4, 20)]), L); p.fill(poly([(5, 8), (8, 5), (15, 5), (18, 8), (18, 13), (11, 15), (5, 13)]), '7a4a2c 9c6840 bc8856 dcb080'); p.fill(poly([(7, 16), (16, 16), (16, 20), (7, 20)]), '5e3622 7c4c30 9a6642')
    p.line([(9, 5), (9, 2), (14, 2), (14, 5)], '6c4028'); p.px([(11, 14), (12, 14), (11, 15), (12, 15)], 'ffd070'); p.px([(11, 17), (12, 17)], 'ffd070'); return p.ink()
def feed():
    p = sack('6a4a1c c89a3c f0cc70'); return p
def cart():
    p = Pic(); p.fill(oval(11.5, 7, 7.5, 4), '3a4252 525c70 6e7a90 909cb0'); p.fill(poly([(2, 7), (21, 7), (19, 17), (4, 17)]), '5a3a22 7a5230 9c7040 bc9054'); p.line([(2, 7), (21, 7)], '8a96a4'); p.line([(3, 8), (20, 8)], '525c70'); p.line([(7, 9), (8, 16)], '525c70'); p.line([(16, 9), (15, 16)], '525c70')
    for x in (7, 16): p.fill(oval(x, 19, 2.8, 2.8), '2a2e38 4a5260 7c8896'); p.px([(x, 19)], 'd2dce6')
    return p.ink()
P = {'f_i_fert_basic': sack('3a5a24 6a9a3c a4d060'), 'f_i_fert_quality': sack('5a6a7a a8bac8 e8f0f6'), 'f_i_fert_deluxe': sack('8a5a1c e0a838 ffe490'), 'f_i_fert_retain': sack('1c4a7a 3c8cc8 98d8f4'), 'f_i_crab_pot': crab(), 'f_i_geode': geode(), 'th_ore': ore(), 'th_whet': whet(), 'th_plates': plates(), 'th_pack': pack(), 'th_feed': feed(), 'th_cart': cart()}
# the stones you step on to wake a circle (v3.6.1): 32x32, dark, then lit in each element's colour
def stone(el, lit):
    n = 32; y, x = np.mgrid[0:n, 0:n]; a = np.zeros((n, n, 4), 'uint8'); S = hx('3a3444 524a5e 72687e 948a9c b6acba d8d0d6'); E = hx(['a83a10 ff8238 ffd89a', '1a5a98 4ab0f4 c4ecff', '3a7a5a 86dca8 e4ffe8', '80602a dcae5c fff0c0'][el])
    q = np.hypot((x - 15.5) / 14.5, (y - 13.0) / 12.0); side = (np.hypot((x - 15.5) / 14.5, (y - 18.0) / 12.0) <= 1) & (q > 1)
    r = np.random.RandomState(5).rand(n, n)
    for v in range(n):
        for u in range(n):
            if side[v, u]: a[v, u] = (*S[1 if u < 20 else 0], 255)
            elif q[v, u] <= 1:
                t = 3.2 - (u - 15.5) * .05 - (v - 13) * .05 + (r[v, u] - .5) * .9
                if q[v, u] > .86: t += 1.2 if (u + v) < 27 else -.4
                elif q[v, u] > .74: t = 1.0
                c = S[int(np.clip(t, 0, 5))]; a[v, u] = (*(tuple(int(c[i] * .55 + E[1][i] * .45) for i in range(3)) if lit and q[v, u] <= .74 else c), 255)
                if lit and .74 < q[v, u] <= .86: a[v, u] = (*E[1], 255)
    g = Image.new('L', (n, n)); d = ImageDraw.Draw(g)
    if el == 0: d.line([(15, 5), (11, 12), (12, 17), (16, 20), (20, 17), (20, 12), (17, 10), (15, 5)], 255); d.line([(16, 14), (16, 18)], 255)
    if el == 1: [d.line([(8, y0), (12, y0 - 3), (16, y0), (20, y0 - 3), (23, y0)], 255) for y0 in (10, 15, 20)]
    if el == 2: d.arc((9, 5, 19, 13), 180, 60, 255); d.line([(8, 14), (23, 14)], 255); d.arc((12, 13, 22, 21), 270, 150, 255)
    if el == 3: d.polygon([(15, 5), (23, 13), (16, 21), (8, 13)], outline=255); d.polygon([(15, 10), (18, 13), (16, 16), (12, 13)], outline=255)
    m = np.asarray(g) > 0
    for v, u in zip(*np.nonzero(m)):
        a[v, u] = (*(E[2] if lit else S[0]), 255)
        if not lit and v + 1 < n and not m[v + 1, u] and q[v + 1, u] < .74: a[v + 1, u] = (*S[4], 255)
    p = Pic(); o = a[..., 3] > 0; e = np.zeros_like(o)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): e |= np.roll(o, (dy, dx), (0, 1))
    a[e & ~o] = (24, 16, 26, 255); p.a = a; return p
B = {f'pz_{"on" if l else "off"}{e}': stone(e, l) for l in (0, 1) for e in range(4)}
sheet = Image.new('RGBA', (256, Z * 2 + 32)); p = OUT + '/atlas.json'; at = json.load(open(p))
for i, (k, v) in enumerate(P.items()): x, y = i % 8 * Z, i // 8 * Z; sheet.paste(Image.fromarray(v.a), (x, y)); at[k] = {'f': 'things.png', 'r': [x, y, Z, Z]}
for i, (k, v) in enumerate(B.items()): sheet.paste(Image.fromarray(v.a), (i * 32, Z * 2)); at[k] = {'f': 'things.png', 'r': [i * 32, Z * 2, 32, 32]}
sheet.save(OUT + '/things.png'); json.dump(at, open(p, 'w'), separators=(',', ':')); print('things.png', sheet.size, len(P) + len(B))
if len(sys.argv) > 2: g = Image.new('RGB', sheet.size, (40, 66, 60)); g.paste(sheet, (0, 0), sheet); g.resize((g.width * 6, g.height * 6), 0).save(sys.argv[2])
