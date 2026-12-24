#!/usr/bin/env python3
"""Paints five of the Long Road's pictures from the game's own art (v3.6.1), so each shows what its words say: a camp with a fire, a
caravan with its wheel off, a well, a still pool, a card sharp on a stump. 288x320, over art/cards/ev_*.png. modes_export.py writes
other pictures under the same names: run this after it.   python3 -I tools/bake_road.py project/art [sheet.png]"""
import sys, json, math
import numpy as np
from PIL import Image, ImageDraw
A = sys.argv[1]; W, H = 288, 320; w, h = W // 2, H // 2; AT = json.load(open(A + '/atlas.json')); yy, xx = np.mgrid[0:h, 0:w]
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16.0; BAY = B4[yy % 4, xx % 4]
def hx(s): return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s.split()], 'float32')
def noise(c, seed):
    q = np.random.RandomState(seed).rand(h // c + 3, w // c + 3); y, x = yy / c, xx / c; i, j = y.astype(int), x.astype(int); u, v = y - i, x - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
    return (q[i, j] * (1 - v) + q[i, j + 1] * v) * (1 - u) + (q[i + 1, j] * (1 - v) + q[i + 1, j + 1] * v) * u
def pick(ramp, t): P = hx(ramp); return P[np.clip(np.floor(t * (len(P) - 1) + BAY), 0, len(P) - 1).astype(int)]
class Pic:                      # painted at half size and doubled; pieces of the game go on at full size
    def __init__(s, sky, top=0., bot=1.): s.a = pick(sky, np.clip((yy / h - top) / (bot - top), 0, 1)); s.im = None
    def put(s, m, col): s.a[m] = col[m] if getattr(col, 'ndim', 1) == 3 else hx(col)[0]
    def stars(s, n, seed, y1):
        r = np.random.RandomState(seed)
        for _ in range(n): y, x = r.randint(2, y1), r.randint(w); s.a[y, x] = hx('fff6d8 b8c8f0 8090c0')[r.randint(3)]
    def ridge(s, y0, amp, seed, ramp, c=24): t = y0 - (noise(c, seed)[0] * amp + noise(6, seed + 1)[0] * amp * .3); m = yy > t[None, :]; s.put(m, pick(ramp, np.clip((yy - t[None, :]) / 40, 0, 1))); return t
    def ground(s, y0, ramp, seed, bump=3): t = y0 + noise(16, seed)[0] * bump; m = yy > t[None, :]; s.put(m, pick(ramp, np.clip(.28 + (yy - y0) / (h - y0) * .35 + (noise(4, seed + 2) - .5) * .5 + (noise(16, seed + 3) - .5) * .35, 0, 1)))
    def big(s): s.im = Image.fromarray(s.a.clip(0, 255).astype('uint8')).resize((W, H), 0).convert('RGBA'); return s
    def piece(s, k, x, y, sc=1.0, dark=1.0, flip=False, rot=0, tint=None):      # x, y: the foot of it, in full-size pixels
        d = AT[k]; r = d['r']; im = Image.open(A + '/' + d['f']).convert('RGBA').crop((r[0], r[1], r[0] + r[2], r[1] + r[3])); s.stamp(im, x, y, sc, dark, flip, rot, tint)
    def who(s, sheet, x, y, d=0, sc=2, dark=1.0, flipv=False, cut=32, tint=None):
        im = Image.open(A + '/chars/%s.png' % sheet).convert('RGBA').crop((0, 128 + d * 32, 32, 160 + d * 32)); im = im.crop((0, 0, 32, cut)); im = im.transpose(1) if flipv else im; s.stamp(im, x, y, sc, dark, tint=tint)
    def stamp(s, im, x, y, sc=1.0, dark=1.0, flip=False, rot=0, tint=None):
        if flip: im = im.transpose(0)
        if sc != 1: im = im.resize((int(im.width * sc), int(im.height * sc)), 0)
        if rot: im = im.rotate(rot, 0, True)
        a = np.asarray(im).astype('float32').copy(); t = hx(tint)[0] / 255 if tint else np.ones(3); a[..., :3] *= dark * t; s._over(Image.fromarray(a.clip(0, 255).astype('uint8')), int(x - im.width / 2), int(y - im.height))
    def _over(s, im, x, y): l = Image.new('RGBA', (W, H)); l.paste(im, (x, y)); s.im.alpha_composite(l)
    def shade(s, x, y, rx, ry, k=.45): m = np.kron(((xx * 2 - x) / rx) ** 2 + ((yy * 2 - y) / ry) ** 2 < 1, np.ones((2, 2))) > 0; a = np.asarray(s.im).copy(); a[m, :3] = (a[m, :3] * (1 - k)).astype('uint8'); s.im = Image.fromarray(a)
    def light(s, lamps, amb):      # everything darkened to `amb`, then lit in steps round each lamp: (x, y, reach, colour)
        a = np.asarray(s.im).astype('float32').copy(); k = np.ones((h, w, 3)) * hx(amb)[0] / 255
        for x, y, r, c in lamps: d = np.hypot(xx * 2 - x, (yy * 2 - y) * 1.15) / r; f = np.floor(np.clip(1 - d, 0, 1) ** 1.2 * 9 + BAY) / 9; k += f[..., None] * hx(c)[0] / 255
        a[..., :3] = (a[..., :3] * np.repeat(np.repeat(k, 2, 0), 2, 1)).clip(0, 255); s.im = Image.fromarray(a.astype('uint8'))
    def dots(s, n, box, cols, seed, sz=2):
        r = np.random.RandomState(seed); d = ImageDraw.Draw(s.im); P = hx(cols).astype(int)
        for _ in range(n): x, y = r.randint(box[0], box[2]) // 2 * 2, r.randint(box[1], box[3]) // 2 * 2; d.rectangle((x, y, x + sz - 1, y + sz - 1), fill=tuple(P[r.randint(len(P))]) + (255,))
    def save(s, k): s.im.convert('RGB').save(A + '/cards/ev_%s.png' % k); return s.im
def flame(sc=1):
    n = 22; im = np.zeros((n + 6, n, 4), 'uint8'); C = hx('8a1e10 d8401a ff8a2a ffc850 fff2b0').astype(int)
    for y in range(n + 6):
        for x in range(n):
            u = (x - n / 2 + .5) + math.sin(y * .55) * 1.6; v = (n + 5 - y) / (n + 5); wd = (1 - v) ** .75 * 9.5 * (1 if v > .12 else .8); q = abs(u) / max(wd, .1)
            tongue = v < .72 + .28 * math.cos(u * 1.15)
            if q < 1 and tongue: im[y, x] = (*C[int(np.clip((1 - q) * 3.4 + (1 - v) * 2.2 - .8, 0, 4))], 255)
    return Image.fromarray(im).resize((n * 2 * sc, (n + 6) * 2 * sc), 0)
def card(back='8a2a3a', w_=11, h_=15, face=False):
    im = Image.new('RGBA', (w_, h_)); d = ImageDraw.Draw(im); d.rectangle((0, 0, w_ - 1, h_ - 1), fill='#1a1014'); d.rectangle((1, 1, w_ - 2, h_ - 2), fill='#f0e6cc'); d.rectangle((2, 2, w_ - 3, h_ - 3), fill='#' + back)
    if face: d.rectangle((3, 9, w_ - 4, h_ - 4), fill='#f0e6cc')
    else: d.polygon([(w_ // 2, 4), (w_ - 4, h_ // 2), (w_ // 2, h_ - 5), (3, h_ // 2)], fill='#ffd070')
    return im.resize((w_ * 2, h_ * 2), 0)
GRASS = '0e2016 183420 26502a 3a6e34 549040 78b050'; out = {}
# ---- camp
p = Pic('0c1030 141a44 22285c 3a3670 5a4680', 0, .62); p.stars(46, 4, 80); m = np.hypot(xx - 112, yy - 24) < 10; p.put(m, 'f4ecc8'); p.put(np.hypot(xx - 108, yy - 21) < 9, pick('0c1030 141a44 22285c', np.full((h, w), .5)))
p.ridge(84, 34, 11, '2a2a5a 24244e 1c1e44 16183a'); p.ridge(98, 16, 17, '1a2242 151c38 10162e', 16); p.ground(108, GRASS, 21); p.big()
for x, y, k, d in ((18, 236, 'cl_pineT', .5), (62, 228, 'cl_pineS', .42), (110, 226, 'cl_pine2', .36), (172, 226, 'cl_pineS', .36), (222, 230, 'cl_pineT', .42), (272, 240, 'cl_pine', .5)): p.piece(k, x, y, 1.0, d)
p.shade(92, 262, 74, 14); p.piece('a11_tent', 88, 270, 1.6); p.shade(196, 288, 44, 11); p.piece('na_firepit', 196, 300, 1.7); p.stamp(flame(), 196, 288); p.shade(252, 290, 20, 6); p.who('hl_F230', 250, 296, 3, 2); p.piece('cl_log', 146, 304, 1.3)
p.light([(196, 262, 190, 'ff9c50'), (196, 262, 80, '7a4a20')], '7480aa'); p.stamp(flame(), 196, 288); p.dots(26, (150, 110, 244, 236), 'ffb050 ff7a30 ffe090', 3); out['camp'] = p.save('camp')
# ---- caravan: the road at noon, the wagon down on one corner, its wheel on the grass
p = Pic('4a90c8 6aaed8 92c8e4 bce0ec e4f0e8', 0, .55); c = noise(24, 5) * .6 + noise(8, 6) * .4; p.put((c > .60) & (yy < 60), pick('d4e8f0 f0f8fa ffffff', np.clip((c - .60) * 6, 0, 1))); p.ridge(78, 26, 31, '6a94a8 5a8698 4c7888'); p.ridge(94, 14, 33, '4a8068 3c7058 30604c', 12); p.ground(98, '2e6430 3e8038 549a40 70b44c 90cc5e', 25)
rd = np.abs(yy - 134 - np.sin(xx * .035) * 5) < 13 + noise(6, 40) * 4; p.put(rd, pick('7a5430 956a3c b0844c c89c60 dcb478', np.clip(.4 + (noise(4, 41) - .5) * .7 + (noise(12, 42) - .5) * .5, 0, 1))); p.big()
p.piece('cl_oak1', 30, 214); p.piece('cl_oak1', 262, 206, .9); p.piece('sh_bush', 206, 206, .9)
g = Image.new('RGBA', (92, 78)); d = ImageDraw.Draw(g)       # the wagon, drawn small and doubled
d.pieslice((8, 2, 84, 76), 180, 360, fill='#2a1c18'); d.pieslice((10, 4, 82, 74), 180, 360, fill='#d8ccb0')
for q, col in ((10, 'b4a486'), (24, 'eadfc6'), (42, 'f4ecd8'), (58, 'd0c2a2'), (72, 'a8987a')): d.pieslice((10, 4, 82, 74), 180 + q * 2, 180 + q * 2 + 14, fill='#' + col)
for q in (26, 46, 66): d.line((q, 39, 46 + (q - 46) * .55, 6), fill='#9a8a6c')
d.ellipse((34, 16, 58, 52), fill='#2a1c18'); d.ellipse((36, 18, 56, 52), fill='#4a3426'); d.rectangle((4, 38, 88, 58), fill='#2a1a14'); d.rectangle((6, 40, 86, 56), fill='#8a5630')
for q in (40, 45, 51): d.line((6, q, 86, q), fill='#b4783f'); d.line((6, q + 1, 86, q + 1), fill='#6c4024')
for q in (14, 46, 78): d.rectangle((q, 39, q + 3, 57), fill='#5a341e')
def wheel(z):
    m_ = Image.new('RGBA', (z, z)); e = ImageDraw.Draw(m_); e.ellipse((0, 0, z - 1, z - 1), fill='#24140e'); e.ellipse((1, 1, z - 2, z - 2), fill='#a06a38'); e.ellipse((4, 4, z - 5, z - 5), fill=(0, 0, 0, 0)); c_ = z / 2 - .5
    for q in range(8): e.line((c_, c_, c_ + math.cos(q * math.pi / 4) * (z / 2 - 3), c_ + math.sin(q * math.pi / 4) * (z / 2 - 3)), fill='#7a4a26', width=2)
    e.ellipse((c_ - 3, c_ - 3, c_ + 3, c_ + 3), fill='#24140e'); e.ellipse((c_ - 2, c_ - 2, c_ + 2, c_ + 2), fill='#d09a58'); return m_
g.alpha_composite(wheel(27), (56, 50)); p.shade(132, 280, 100, 14); p.stamp(g, 134, 294, 2, rot=6); p.shade(46, 300, 26, 7); wh = wheel(27); p.stamp(wh, 44, 306, 2)
p.piece('pk_sacks', 222, 308, 1.2); p.shade(112, 306, 20, 6, .35); p.who('hl_F321', 112, 314, 0, 2); p.dots(10, (0, 230, 288, 318), 'fff0a0 f0a0c0 ffffff', 9); out['caravan'] = p.save('caravan')
# ---- well: evening, cards all round it and more going down
p = Pic('2a1c4c 4a2a62 7c3e6e b05c6c e08c6a f4bc7c', 0, .6); p.stars(14, 8, 26); p.ridge(86, 22, 51, '54305e 482a56 3c244c'); p.ridge(100, 12, 53, '34264a 2c2242 241e3a', 12); p.ground(104, '142018 20341f 324e2a 4a6a36 688842', 55); p.big()
p.piece('cl_oak1', 44, 236, 1.1, .62); p.piece('cl_pineT', 258, 232, 1.0, .5); p.piece('cl_pineS', 212, 222, 1.0, .42); p.shade(150, 292, 74, 16); p.piece('cl_well', 150, 300, 1.55)
for x, y, r, b in ((58, 296, 24, '8a2a3a'), (84, 314, -38, '2a5a8a'), (232, 300, -20, '3a6a3a'), (252, 316, 40, '5a3a7a'), (28, 316, 70, '8a5a2a'), (212, 318, 12, '8a2a3a')): p.shade(x, y - 4, 14, 6, .35); p.stamp(card(b), x, y, rot=r)
p.light([(150, 246, 130, '7ab8c8'), (150, 246, 60, '4a98a8')], 'b0a4c0')
for x, y, r, b in ((150, 232, 8, '8a2a3a'), (124, 176, -30, '2a5a8a'), (182, 150, 28, '5a3a7a')): p.stamp(card(b), x, y, rot=r)
p.dots(22, (104, 150, 200, 260), 'c8f4f8 7ad0dc ffffff', 13); out['well'] = p.save('well')
# ---- the still pool: you on the bank, and one below who's turned the other way
p = Pic('081428 0e2040 183458 285070 40708a', 0, .4); p.stars(40, 14, 50); p.put(np.hypot(xx - 36, yy - 20) < 9, 'eaf4f0'); p.ridge(62, 22, 71, '142c44 10243a 0c1c30'); p.ground(70, '0c1e1c 142e26 1e4434 2c5c42 407a52', 75, 2)
pool = ((xx - 72) / 66.0) ** 2 + ((yy - 122) / 33.0) ** 2 + (noise(8, 77) - .5) * .16; p.put(pool < 1.10, '081418'); p.put(pool < 1.05, '3a5a50'); wm = pool < 1.0; p.put(wm, pick('0a2038 10304c 1c4a68 2c6a84 4a92a4', np.clip(.62 - (yy - 92) / 66 * .5 + (noise(12, 78) - .5) * .2, 0, 1)))
p.put(wm & (np.hypot((xx - 36) / 1.0, (yy - 132) / .6) < 9), 'cfe8e6'); p.put(wm & (yy % 5 == 2) & (noise(6, 79) > .66), '6ab4bc'); p.big()
for x, y, k in ((20, 158, 'cl_pineT'), (76, 148, 'cl_pineS'), (222, 148, 'cl_pineS'), (270, 158, 'cl_pineT')): p.piece(k, x, y, 1.0, .40, tint='a0c8e0')
p.shade(150, 184, 24, 6); p.who('hl_M421', 150, 194, 0, 3); lay = Image.open(A + '/chars/hl_M421.png').convert('RGBA').crop((0, 160, 32, 192)).transpose(1); a = np.asarray(lay).astype('float32').copy(); a[..., :3] = a[..., :3] * .5 + hx('1c5a78')[0] * .5; a[::4, :, 3] *= .35; a[..., 3] *= .82; p.stamp(Image.fromarray(a.astype('uint8')), 150, 286, 3)
for x, y in ((66, 268), (238, 250), (206, 298)): p.piece('sh_moonlily', x, y, 1.3)
p.piece('a13_reedL', 24, 306, 1.0, .6); p.piece('a13_reedL', 270, 312, 1.0, .6); p.piece('a13_reedS', 58, 316, 1.0, .6); p.light([(72, 250, 150, '30586a')], 'd8e4f0')
for x, y, r in ((104, 262, 12), (196, 270, -14)): q = np.asarray(card('2a5a8a').rotate(r, 0, True)).astype('float32').copy(); q[..., :3] = q[..., :3] * .7 + hx('3a90a8')[0] * .3; p.stamp(Image.fromarray(q.astype('uint8')), x, y)
out['mirror'] = p.save('mirror')
# ---- the card sharp: a lamp, a stump, a fan of cards
p = Pic('0a0e18 101a22 18282a 203630', 0, .7); p.ground(110, '0e1a14 182a1c 263e26 385432 506e40', 85); p.big()
for x, y, k, d in ((20, 232, 'cl_pineT', .5), (70, 222, 'cl_pineU', .34), (118, 216, 'cl_pineM', .28), (168, 216, 'cl_pineU', .28), (216, 222, 'cl_pineT', .36), (268, 234, 'cl_pine', .5)): p.piece(k, x, y, 1.25, d)
p.shade(140, 300, 78, 14); p.piece('a11_log', 134, 312, 1.7, .95); p.who('hl_M431', 140, 274, 0, 4, tint='a8a0c0')
for i in range(5): t = i - 2; p.stamp(card(['8a2a3a', '2a5a8a', '3a6a3a', '5a3a7a', '8a5a2a'][i], face=True), 140 + t * 17, 260 + abs(t) * 5, rot=-t * 15)
p.piece('tf_lampo', 236, 306, 2.0); p.light([(236, 240, 190, 'ffb464'), (236, 240, 70, '6a4a20'), (140, 236, 90, '4a3420')], '6a7088'); p.dots(16, (30, 90, 260, 220), 'ffe090 c8a050', 21); out['sharp'] = p.save('sharp')
print('ev_*.png', len(out))
if len(sys.argv) > 2:
    g = Image.new('RGB', (W * 5 + 40, H)); [g.paste(v.convert('RGB'), (i * (W + 10), 0)) for i, v in enumerate(out.values())]; g.save(sys.argv[2])
