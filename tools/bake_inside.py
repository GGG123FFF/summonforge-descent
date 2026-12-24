#!/usr/bin/env python3
"""The shells of the indoor rooms (v1.7): walls, floor, windows and what's fixed to them, one picture a room, so that no two
look alike. Drawn at half size and doubled, to match the furniture. The furniture itself (room_pieces) stands on top.
The window places have to match WINS in world_core.gd, where the daylight comes in.
  python3 -I tools/bake_inside.py <project/art> [room ...]"""
import sys, math, random
from PIL import Image, ImageDraw
OUT = sys.argv[1]; ONLY = sys.argv[2:]
X0, Y0, X1, Y1, WB = 128, 70, 512, 310, 148          # the room, in half pixels, and the foot of the back wall
def mul(c, k): return tuple(max(0, min(255, int(v * k))) for v in c[:3])
def mix(a, b, t): return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3))
class R:
    def __init__(s, name, seed, void=(17, 13, 13)):
        s.n = name; s.r = random.Random(seed); s.im = Image.new('RGB', (640, 360), void); s.q = ImageDraw.Draw(s.im)
    def box(s, x0, y0, x1, y1, c):
        if x1 >= x0 and y1 >= y0: s.q.rectangle([x0, y0, x1, y1], fill=c)
    def bev(s, x0, y0, x1, y1, c, o=None):           # a solid block: lit on top and left, dark below
        s.box(x0, y0, x1, y1, o or mul(c, .42)); s.box(x0 + 1, y0 + 1, x1 - 1, y1 - 1, c); s.box(x0 + 1, y0 + 1, x1 - 1, y0 + 1, mul(c, 1.28)); s.box(x0 + 1, y1 - 1, x1 - 1, y1 - 1, mul(c, .74))
    # ---- floors
    def boards(s, c, h=8, lo=.90, hi=1.08, gap=.70, nails=True, long_=(38, 84)):
        for j, y in enumerate(range(WB, Y1, h)):
            x = X0 - s.r.randrange(0, 50)
            while x < X1:
                w = s.r.randrange(*long_); k = mul(c, s.r.uniform(lo, hi)); a, b = max(X0, x), min(X1 - 1, x + w - 1); e = min(Y1 - 1, y + h - 1)
                if b >= X0:
                    s.box(a, y, b, e, k); s.box(a, y, b, y, mul(k, 1.09)); s.box(a, e, b, e, mul(c, gap))
                    if x + w - 1 < X1: s.box(b, y, b, e, mul(c, gap))
                    for _ in range(max(1, w // 18)):
                        gx = s.r.randrange(a, max(a + 1, b - 6)); gy = y + s.r.randrange(2, max(3, h - 2)); s.box(gx, gy, min(b - 1, gx + s.r.randrange(4, 14)), gy, mul(k, .92))
                    if nails and h > 6: s.box(a + 1, y + h // 2, a + 1, y + h // 2, mul(k, .6)); s.box(max(a, b - 2), y + h // 2, max(a, b - 2), y + h // 2, mul(k, .6))
                x += w
    def flags(s, c, hs=(11, 15), ws=(14, 27), lo=.88, hi=1.06, joint=.72):
        s.box(X0, WB, X1 - 1, Y1 - 1, mul(c, joint)); y = WB
        while y < Y1:
            h = s.r.randrange(*hs); x = X0 - s.r.randrange(0, 16)
            while x < X1:
                w = s.r.randrange(*ws); k = mul(c, s.r.uniform(lo, hi)); a, b, e = max(X0, x), min(X1 - 1, x + w - 2), min(Y1 - 1, y + h - 2)
                if b > a and e > y:
                    s.box(a, y, b, e, k); s.box(a, y, b, y, mul(k, 1.10)); s.box(a, e, b, e, mul(k, .88))
                    for px, py in ((a, y), (b, y), (a, e), (b, e)): s.box(px, py, px, py, mul(c, joint * 1.1))
                    for _ in range(2): s.box((p := s.r.randrange(a, b + 1)), (v := s.r.randrange(y, e + 1)), min(b, p + 1), v, mul(k, .90))
                x += w
            y += h
    def check(s, a, b, n=12):
        for j, y in enumerate(range(WB, Y1, n)):
            for i, x in enumerate(range(X0, X1, n)):
                c = mul(a if (i + j) % 2 else b, s.r.uniform(.95, 1.04)); e, f = min(X1 - 1, x + n - 1), min(Y1 - 1, y + n - 1); s.box(x, y, e, f, mul(c, .80)); s.box(x, y, e - 1, f - 1, c); s.box(x, y, e - 1, y, mul(c, 1.08))
                if s.r.random() < .4: p, v = s.r.randrange(x, max(x + 1, e - 4)), s.r.randrange(y, max(y + 1, f)); s.box(p, v, min(e - 1, p + 3), v, mul(c, 1.10))
    def parquet(s, c, n=16):
        for j, y in enumerate(range(WB, Y1, n)):
            for i, x in enumerate(range(X0, X1, n)):
                for k in range(4):
                    d = mul(c, s.r.uniform(.93, 1.06)); m = n // 4
                    if (i + j) % 2: a = (x, y + k * m, x + n - 1, y + k * m + m - 1)
                    else: a = (x + k * m, y, x + k * m + m - 1, y + n - 1)
                    a = (a[0], a[1], min(X1 - 1, a[2]), min(Y1 - 1, a[3]))
                    if a[3] < a[1]: continue
                    s.box(*a, mul(c, .78)); s.box(a[0], a[1], max(a[0], a[2] - 1), max(a[1], a[3] - 1), d)
    def bricks(s, c, h=6, w=13, box=None, joint=.64, lo=.88, hi=1.08):
        a0, b0, a1, b1 = box or (X0, WB, X1 - 1, Y1 - 1); s.box(a0, b0, a1, b1, mul(c, joint))
        for j, y in enumerate(range(b0, b1 + 1, h)):
            for x in range(a0 - (j % 2) * (w // 2), a1 + 1, w):
                a, b, e = max(a0, x), min(a1, x + w - 2), min(b1, y + h - 2)
                if b >= a and e >= y: k = mul(c, s.r.uniform(lo, hi)); s.box(a, y, b, e, k); s.box(a, y, b, y, mul(k, 1.10))
    def straw(s, n, cs=((226, 190, 98), (196, 158, 74), (240, 212, 130)), box=(X0 + 6, WB + 8, X1 - 8, Y1 - 4), lump=None):
        for _ in range(n):
            if lump: x, y = int(s.r.gauss(lump[0], lump[2])), int(s.r.gauss(lump[1], lump[3]))
            else: x, y = s.r.randrange(box[0], box[2]), s.r.randrange(box[1], box[3])
            if not (box[0] <= x < box[2] - 6 and box[1] <= y < box[3] - 3): continue
            c = s.r.choice(cs); w = s.r.randrange(3, 7); d = s.r.choice((-1, 0, 1, 1)); s.q.line([(x, y + 1), (x + w, y + d + 1)], fill=(120, 90, 50)); s.q.line([(x, y), (x + w, y + d)], fill=c)
    # ---- walls
    def plaster(s, c, y0=Y0, y1=WB - 1):
        s.box(X0, y0, X1 - 1, y1, c)
        for _ in range(260):
            x, y = s.r.randrange(X0, X1 - 8), s.r.randrange(y0, y1); s.box(x, y, x + s.r.randrange(1, 7), y, mul(c, s.r.choice((.96, .97, 1.03, 1.04))))
        for y in range(y0, min(y1, y0 + 9)): s.box(X0, y, X1 - 1, y, mul(c, .72 + .03 * (y - y0))) if (y - y0) % 2 == 0 or y - y0 < 4 else None
    def lap(s, c, h=9, y0=Y0, y1=WB - 1):               # boards laid along the wall
        for j, y in enumerate(range(y0, y1 + 1, h)):
            x = X0 - s.r.randrange(0, 70)
            while x < X1:
                w = s.r.randrange(60, 130); k = mul(c, s.r.uniform(.94, 1.05)); a, b, e = max(X0, x), min(X1 - 1, x + w - 1), min(y1, y + h - 1)
                if b >= X0:
                    s.box(a, y, b, e, k); s.box(a, y, b, y, mul(k, 1.12)); s.box(a, e, b, e, mul(k, .66)); s.box(b, y, b, e, mul(k, .7))
                    for _ in range(3): gx = s.r.randrange(a, max(a + 1, b - 8)); s.box(gx, y + s.r.randrange(2, max(3, h - 2)), min(b, gx + 9), y + 3, mul(k, .95)) if s.r.random() < .4 and e > y + 4 else None
                x += w
    def upright(s, c, w=9, y0=Y0, y1=WB - 1, slit=0.0):    # boards up and down it
        for x in range(X0, X1, w):
            k = mul(c, s.r.uniform(.90, 1.07)); s.box(x, y0, min(X1 - 1, x + w - 1), y1, k); s.box(x, y0, x, y1, mul(k, 1.14)); s.box(min(X1 - 1, x + w - 1), y0, min(X1 - 1, x + w - 1), y1, mul(k, .55))
            for _ in range(4): gy = s.r.randrange(y0, max(y0 + 1, y1 - 8)); s.box(x + 2 + s.r.randrange(0, max(1, w - 5)), gy, x + 2 + s.r.randrange(0, max(1, w - 5)), gy + s.r.randrange(3, 9), mul(k, .90)) if w > 6 else None
            if s.r.random() < slit: gy = s.r.randrange(y0 + 14, y1 - 26); s.box(min(X1 - 1, x + w - 1), gy, min(X1 - 1, x + w - 1), gy + s.r.randrange(10, 24), (255, 232, 170))
    def stone(s, c, y0=Y0, y1=WB - 1, hs=(8, 12), ws=(12, 24)):
        s.box(X0, y0, X1 - 1, y1, mul(c, .48)); y = y0
        while y <= y1:
            h = s.r.randrange(*hs); x = X0 - s.r.randrange(0, 14)
            while x < X1:
                w = s.r.randrange(*ws); k = mul(c, s.r.uniform(.82, 1.12)); a, b, e = max(X0, x), min(X1 - 1, x + w - 2), min(y1, y + h - 2)
                if b > a + 1 and e > y:
                    s.box(a, y, b, e, k); s.box(a + 1, y, b - 1, y, mul(k, 1.22)); s.box(a, e, b, e, mul(k, .72))
                    for px, py in ((a, y), (b, y), (a, e), (b, e)): s.box(px, py, px, py, mul(c, .5))
                    s.box((p := s.r.randrange(a, b)), (v := s.r.randrange(y + 1, max(y + 2, e))), p + 1, v, mul(k, .86))
                x += w
            y += h
    def paper(s, kind, c, d, y0=Y0, y1=WB - 1):
        s.box(X0, y0, X1 - 1, y1, c)
        if kind == 'stripe':
            for x in range(X0, X1, 12): s.box(x, y0, min(X1 - 1, x + 5), y1, d)
        elif kind == 'sprig':
            for j, y in enumerate(range(y0 + 5, y1 - 3, 11)):
                for x in range(X0 + 7 + (j % 2) * 9, X1 - 6, 18): g = mix(mul(d, .6), (96, 132, 84), .8); s.box(x - 1, y - 1, x + 1, y - 1, d); s.box(x, y - 2, x, y, d); s.box(x, y - 1, x, y - 1, (255, 240, 190)); s.box(x + 1, y + 1, x + 1, y + 2, g); s.box(x + 2, y + 3, x + 3, y + 3, g); s.box(x - 1, y + 2, x, y + 2, g)
        elif kind == 'damask':
            for j, y in enumerate(range(y0 + 4, y1 - 7, 12)):
                for x in range(X0 + 8 + (j % 2) * 9, X1 - 5, 18): s.q.polygon([(x, y - 4), (x + 4, y), (x, y + 4), (x - 4, y)], fill=d); s.box(x, y - 1, x, y + 1, c); s.box(x - 1, y + 6, x + 1, y + 6, d)
        elif kind == 'star':
            for j, y in enumerate(range(y0 + 5, y1 - 2, 10)):
                for x in range(X0 + 7 + (j % 3) * 7, X1 - 4, 21): s.box(x - 1, y, x + 1, y, d); s.box(x, y - 1, x, y + 1, d); s.box(x + 9, y + 4, x + 9, y + 4, mix(c, d, .6))
        for y in range(y0, y0 + 5): s.box(X0, y, X1 - 1, y, mul(c, .66 + .06 * (y - y0)))
    def dado(s, c, y0, y1=WB - 1, w=24, flat=False):        # panelling along the bottom of the wall
        s.box(X0, y0, X1 - 1, y1, c)
        if flat:
            for x in range(X0, X1, 6): s.box(x, y0, x, y1, mul(c, .78)); s.box(x + 1, y0, x + 1, y1, mul(c, 1.08))
        else:
            for x in range(X0 + 2, X1, w):
                b = min(X1 - 2, x + w - 5); s.box(x, y0 + 5, b, y1 - 5, mul(c, .74)); s.box(x + 1, y0 + 6, b, y1 - 5, mul(c, 1.14)); s.box(x + 1, y0 + 6, b - 1, y1 - 6, mul(c, .94))
        s.box(X0, y0 - 2, X1 - 1, y0 + 1, mul(c, 1.22)); s.box(X0, y0 + 2, X1 - 1, y0 + 2, mul(c, .58)); s.box(X0, y0 - 3, X1 - 1, y0 - 3, mul(c, .5))
    def beam(s, y, h, c, ends=True):
        s.box(X0, y, X1 - 1, y + h - 1, c); s.box(X0, y, X1 - 1, y, mul(c, 1.30)); s.box(X0, y + h - 1, X1 - 1, y + h - 1, mul(c, .52))
        for _ in range(30): x = s.r.randrange(X0, X1 - 14); v = y + s.r.randrange(1, max(2, h - 1)); s.box(x, v, x + s.r.randrange(4, 14), v, mul(c, .86))
    def post(s, x, c, w=8, y0=Y0, y1=WB - 1):
        a, b = x - w // 2, x + w // 2 - 1; s.box(a - 1, y0, b + 1, y1, mul(c, .5)); s.box(a, y0, b, y1, c); s.box(a, y0, a, y1, mul(c, 1.28)); s.box(b, y0, b, y1, mul(c, .72))
        for _ in range(4): v = s.r.randrange(y0, max(y0 + 1, y1 - 8)); s.box(a + 2, v, a + 2, v + 6, mul(c, .84))
    def brace(s, x, c, d=1, n=20):
        for i in range(n): a = x + d * i; y = Y0 + 7 + n - i; s.box(min(a, a + d * 3), y, max(a, a + d * 3), y, c); s.box(a, y, a, y, mul(c, 1.25)); s.box(a + d * 4, y, a + d * 4, y, mul(c, .5))
    def foot(s, c, h=4):                                    # skirting, and the shadow the wall drops on the floor
        s.box(X0, WB - h, X1 - 1, WB - 1, c); s.box(X0, WB - h, X1 - 1, WB - h, mul(c, 1.3)); s.box(X0, WB - 1, X1 - 1, WB - 1, mul(c, .45)); px = s.im.load()
        for i in range(8):
            for x in range(X0, X1):
                if i < 4 or (x + i) % 2 == 0: px[x, WB + i] = mul(px[x, WB + i], .60 + .045 * i)
    # ---- what's fixed to them
    def window(s, x, y=86, w=26, h=30, fr=(92, 60, 42), cur=None, view='hill', arch=False):
        x = x // 2; a, b = x - w // 2, x + w // 2 - 1; s.box(a - 3, y - 3, b + 3, y + h + 2, mul(fr, .45)); s.box(a - 2, y - 2, b + 2, y + h + 1, fr); s.box(a - 2, y - 2, b + 2, y - 2, mul(fr, 1.35))
        for v in range(h): s.box(a, y + v, b, y + v, mix((118, 186, 226), (204, 234, 240), v / h))
        if view == 'hill':
            for u in range(a, b + 1): k = y + int(h * .66 + 3 * math.sin(u * .22 + x)); s.box(u, k, u, y + h - 1, (104, 160, 92)); s.box(u, k, u, k, (146, 196, 116)); g = y + int(h * .84 + 2 * math.sin(u * .4)); s.box(u, g, u, y + h - 1, (70, 122, 74))
        elif view == 'sea': s.box(a, y + int(h * .6), b, y + h - 1, (52, 130, 158)); [s.box(u, y + int(h * .6) + 3 + (u * 7) % 8, u + 2, y + int(h * .6) + 3 + (u * 7) % 8, (150, 214, 220)) for u in range(a, b - 2, 5)]
        s.box(a + 3, y + 2, a + 8, y + 3, (240, 252, 255)); s.box(a + 3, y + 4, a + 5, y + 5, (240, 252, 255))
        if arch:
            for i in range(6): s.box(a, y + i, a + 5 - i - (i > 3), y + i, fr); s.box(b - 5 + i + (i > 3), y + i, b, y + i, fr)
        s.box(x - 1, y, x, y + h - 1, fr); s.box(a, y + h // 2, b, y + h // 2 + 1, fr); s.bev(a - 5, y + h + 1, b + 5, y + h + 5, mul(fr, 1.1))
        if cur:
            s.box(a - 7, y - 6, b + 7, y - 5, mul(fr, .7))
            for i in range(h + 1):
                wv = int(9 - 4 * math.sin(min(1, i / h) * math.pi * .55)); s.box(a - 5, y - 4 + i, a - 5 + wv, y - 4 + i, cur); s.box(b + 5 - wv, y - 4 + i, b + 5, y - 4 + i, cur)
                for u in (1, 4, 7):
                    if u < wv: s.box(a - 5 + u, y - 4 + i, a - 5 + u, y - 4 + i, mul(cur, .78)); s.box(b + 5 - u, y - 4 + i, b + 5 - u, y - 4 + i, mul(cur, .78))
            s.box(a - 5, y - 5, b + 5, y - 3, mul(cur, 1.12))
    def chimney(s, x, c, w=46, kind='stone', y1=WB - 1):
        x = x // 2; a, b = x - w // 2, x + w // 2 - 1; s.box(a - 1, Y0, b + 1, y1, mul(c, .4))
        if kind == 'brick': s.bricks(c, 6, 12, (a, Y0, b, y1), .56)
        elif kind == 'plain': s.box(a, Y0, b, y1, c); s.box(a, Y0, a + 1, y1, mul(c, 1.16)); s.box(b - 1, Y0, b, y1, mul(c, .8))
        else:
            for y in range(Y0, y1 + 1, 10):
                u = a - s.r.randrange(0, 8)
                while u <= b:
                    k = s.r.randrange(10, 18); d = mul(c, s.r.uniform(.84, 1.1)); l, r_ = max(a, u), min(b, u + k - 2)
                    if r_ > l: s.box(l, y, r_, min(y1, y + 8), d); s.box(l, y, r_, y, mul(d, 1.2)); s.box(l, min(y1, y + 8), r_, min(y1, y + 8), mul(d, .7))
                    u += k
        px = s.im.load()
        for i in range(36):                                  # soot, going up
            for u in range(x - 13 + i // 4, x + 13 - i // 4):
                if (u + i) % 2 == 0: px[u, y1 - 6 - i] = mul(px[u, y1 - 6 - i], .62 + i * .009)
    def tiles(s, x, w=36, c=(214, 220, 214), d=(92, 138, 160), y0=104):
        x = x // 2; a = x - w // 2
        for v in range(y0, WB - 4, 8):
            for u in range(a, a + w, 9): s.box(u, v, u + 8, v + 7, mul(c, .66)); s.box(u, v, u + 7, v + 6, c); s.box(u + 3, v + 2, u + 4, v + 4, d); s.box(u + 2, v + 3, u + 5, v + 3, d)
        s.box(a - 1, y0 - 1, a + w, y0 - 1, mul(c, .5))
    def bunch(s, x, y, cs, n=9):                              # a bunch of something, hung up to dry
        x = x // 2; s.box(x, y - 6, x, y, (92, 66, 44))
        for i in range(n): u = x + s.r.randrange(-4, 5); v = y + s.r.randrange(2, 13); s.q.line([(x, y), (u, v)], fill=mul(cs[0], .7)); s.box(u - 1, v - 1, u + 1, v + 1, s.r.choice(cs))
        s.box(x - 1, y - 1, x + 1, y, (190, 150, 90))
    def frame(s, x, y, w, h, fn, gilt=(206, 160, 74)):
        x = x // 2; a, b = x - w // 2, x + w // 2; s.box(a - 3, y - 3, b + 3, y + h + 3, mul(gilt, .4)); s.box(a - 2, y - 2, b + 2, y + h + 2, gilt); s.box(a - 2, y - 2, b + 2, y - 2, mul(gilt, 1.3)); s.box(a - 1, y - 1, b + 1, y + h + 1, mul(gilt, .62)); t = Image.new('RGB', (w + 1, h + 1)); fn(ImageDraw.Draw(t), w, h); s.im.paste(t, (a, y))
    def banner(s, x, y, w, h, c, fn=None):
        x = x // 2; a, b = x - w // 2, x + w // 2; s.box(a - 3, y - 3, b + 3, y - 1, (92, 62, 42)); s.box(a - 4, y - 3, a - 3, y - 1, (220, 176, 90)); s.box(b + 3, y - 3, b + 4, y - 1, (220, 176, 90))
        for i in range(h + 1): k = 0 if i < h - 7 else (i - h + 7); s.box(a, y + i, x - k if k else b, y + i, c); s.box(x + k, y + i, b, y + i, c) if k else None
        s.box(a, y, a + 1, y + h, mul(c, 1.25)); s.box(b - 1, y, b, y + h, mul(c, .7)); s.box(a, y, b, y + 1, mul(c, .75)); fn(s.q, x, y) if fn else None
    def lamp(s, x, y=92):
        x = x // 2; s.box(x - 1, y - 6, x, y, (60, 50, 50)); s.bev(x - 4, y, x + 3, y + 10, (70, 58, 52)); s.box(x - 2, y + 2, x + 1, y + 8, (255, 214, 110)); s.box(x - 1, y + 3, x, y + 6, (255, 246, 200)); px = s.im.load()
        for v in range(y - 14, y + 26):
            for u in range(x - 20, x + 20):
                d = math.hypot(u - x, (v - y - 5))
                if 6 < d < 20 and (u + v) % 2 == 0: px[u, v] = mul(mix(px[u, v], (255, 200, 110), .22 * (1 - d / 20)), 1 + .16 * (1 - d / 20))
    def door(s, sill=(118, 104, 92), mat=(150, 112, 62), stripe=(196, 152, 86)):
        s.box(296, 296, 343, 311, mul(sill, .5)); s.box(297, 297, 342, 311, sill); s.box(297, 297, 342, 297, mul(sill, 1.2)); s.box(302, 299, 337, 308, mul(mat, .5)); s.box(303, 300, 336, 307, mat)
        for u in range(305, 336, 4): s.box(u, 300, u + 1, 307, stripe)
        for v in (300, 303, 306): s.box(301, v, 301, v, stripe); s.box(338, v, 338, v, stripe)
    def edge(s, c, top=True):                                 # the cut edge of the walls, all the way round
        for a in ((X0 - 8, Y0 - (8 if top else 0), X0 - 1, Y1 + 7), (X1, Y0 - (8 if top else 0), X1 + 7, Y1 + 7), (X0 - 8, Y1, 295, Y1 + 7), (344, Y1, X1 + 7, Y1 + 7)) + (((X0 - 8, Y0 - 8, X1 + 7, Y0 - 1),) if top else ()): s.box(*a, c)
        s.box(X0 - 8, Y0 - 8, X1 + 7, Y0 - 8, mul(c, 1.35)); s.box(X0 - 8, Y0 - 8, X0 - 8, Y1 + 7, mul(c, 1.2)); s.box(X0 - 1, Y0, X0 - 1, Y1, mul(c, .5)); s.box(X1, Y0, X1, Y1, mul(c, .5)); s.box(X0, Y1, 295, Y1, mul(c, 1.35)); s.box(344, Y1, X1, Y1, mul(c, 1.35)); s.box(X0 - 8, Y1 + 7, 295, Y1 + 7, mul(c, .5)); s.box(344, Y1 + 7, X1 + 7, Y1 + 7, mul(c, .5))
        for k in range(26): x = s.r.randrange(X0, X1 - 14); s.box(x, Y0 - 5 + k % 3 * 2, x + s.r.randrange(6, 16), Y0 - 5 + k % 3 * 2, mul(c, .84))
    def save(s, edge=(78, 56, 44), mat=None):
        s.edge(edge); s.door(*(mat or ())); s.im.resize((1280, 720), 0).quantize(200, method=Image.MEDIANCUT, dither=Image.NONE).save(OUT + '/in_%s.png' % s.n)
OAK, DOAK, PINE, ASH = (128, 86, 56), (84, 54, 42), (176, 126, 78), (150, 122, 96)
rooms = {}
def room(f): rooms[f.__name__] = f; return f

@room
def house():                                             # yours: warm plaster, a blue-grey dado and good wide boards
    s = R('house', 1); s.boards((156, 108, 70), 9); s.paper('sprig', (226, 206, 166), (190, 110, 92)); s.dado((112, 134, 136), 122); s.beam(Y0, 7, OAK)
    for x in (560, 1000 - 2): pass
    s.window(560, cur=(196, 82, 72)); s.window(712, cur=(196, 82, 72)); s.tiles(840); s.foot((84, 100, 104)); s.save((96, 66, 48))
@room
def market():                                            # Marta's shop: cream and green, a striped awning, things on strings
    s = R('market', 2); s.bricks((178, 112, 82), 8, 16, lo=.92, hi=1.06, joint=.74); s.plaster((232, 214, 172)); s.dado((86, 122, 92), 126, flat=True); s.beam(Y0, 6, OAK)
    for x in (256 + 6, 1018): s.post(x // 2, OAK)
    s.window(380, 88, 30, 26, cur=(222, 160, 62)); s.window(900, 88, 30, 26, cur=(222, 160, 62))
    for u in range(284, 357): c = (206, 78, 66) if ((u - 284) // 9) % 2 == 0 else (246, 236, 214); d = 14 + (2 if (u - 284) % 9 in (3, 4, 5) else 0); s.box(u, 76, u, 76 + d, c); s.box(u, 76 + d, u, 76 + d, mul(c, .6)); s.box(u, 76, u, 77, mul(c, .8))
    s.bev(298, 97, 342, 121, (58, 74, 66), (120, 84, 54))
    for j in range(4): s.box(302, 101 + j * 5, 302 + s.r.randrange(12, 24), 102 + j * 5, (206, 214, 200)); s.box(333, 101 + j * 5, 338, 102 + j * 5, (240, 206, 110))
    s.bunch(470, 84, ((236, 226, 200), (222, 206, 170))); s.bunch(820, 84, ((206, 62, 48), (228, 92, 56))); s.bunch(980, 84, ((206, 146, 70), (180, 116, 52))); s.foot((66, 96, 74)); s.save((92, 62, 46), ((118, 104, 92), (150, 62, 56), (236, 214, 170)))
@room
def smith():                                             # the smithy: black stone, a hood over the fire, tools on a rail
    s = R('smith', 3); s.flags((124, 114, 112), lo=.84, hi=1.08); s.stone((118, 108, 110)); s.beam(Y0, 8, DOAK); s.chimney(640, (150, 96, 78), 64, 'brick'); q = s.q
    q.polygon([(292, 128), (347, 128), (338, 112), (301, 112)], fill=(44, 40, 46)); q.polygon([(294, 127), (345, 127), (336, 113), (303, 113)], fill=(92, 86, 94)); s.box(294, 125, 345, 127, (176, 128, 70))
    for a, b in ((160, 268), (374, 490)):
        s.box(a, 88, b, 90, (58, 42, 36)); s.box(a, 88, b, 88, (140, 98, 66))
        for i, u in enumerate(range(a + 6, b - 4, 13)):
            k = i % 5; m = (150, 152, 164); s.box(u, 90, u, 93, (40, 36, 40))
            if k == 0: s.box(u, 93, u + 1, 110, (120, 84, 54)); s.bev(u - 4, 108, u + 5, 114, m)
            elif k == 1: s.q.arc([u - 5, 93, u + 5, 105], 150, 390, fill=(40, 36, 40), width=4); s.q.arc([u - 4, 94, u + 4, 104], 150, 390, fill=m, width=2)
            elif k == 2: s.q.line([(u - 1, 93), (u + 3, 112)], fill=m); s.q.line([(u + 2, 93), (u - 2, 112)], fill=m); s.box(u, 100, u + 1, 101, (60, 56, 62))
            elif k == 3: s.box(u, 93, u + 1, 104, (120, 84, 54)); s.box(u - 1, 104, u + 2, 116, m)
            else: s.q.ellipse([u - 5, 94, u + 6, 105], outline=(52, 46, 52), width=2)
    for _ in range(130): x, y = int(s.r.gauss(320, 46)), WB + int(abs(s.r.gauss(4, 18))); s.box(x, y, x + s.r.randrange(0, 2), y, s.r.choice(((60, 52, 54), (86, 76, 76), (224, 120, 50) if s.r.random() < .2 else (70, 62, 62)))) if X0 < x < X1 - 3 and y < Y1 else None
    s.lamp(560, 96); s.lamp(726, 96); s.foot((74, 66, 70), 5); s.save((66, 56, 58), ((120, 112, 110), (96, 78, 66), (128, 106, 86)))
@room
def healer():                                            # Wick's: clean lime-wash and mint tile, herbs in rows
    s = R('healer', 4); s.flags((178, 170, 152), (13, 17), (18, 30), .93, 1.05, .78); s.plaster((222, 230, 212)); s.bricks((132, 178, 160), 7, 11, (X0, 118, X1 - 1, WB - 1), .72, .95, 1.05); s.box(X0, 115, X1 - 1, 117, (236, 240, 226)); s.box(X0, 118, X1 - 1, 118, (72, 112, 100)); s.beam(Y0, 5, ASH)
    s.window(400, 84, 34, 28, (214, 214, 200), (120, 160, 190)); s.window(900, 84, 34, 28, (214, 214, 200), (120, 160, 190)); s.box(256, 82, 400, 83, (110, 84, 62))
    for i, u in enumerate(range(524, 800, 34)): s.bunch(u, 88, [((112, 150, 88), (146, 176, 104)), ((164, 132, 196), (190, 164, 216)), ((226, 196, 92), (240, 218, 130)), ((206, 122, 130), (228, 158, 160))][i % 4], 11)
    s.foot((190, 196, 180)); s.save((104, 96, 84), ((196, 190, 174), (92, 134, 122), (196, 218, 200)))
@room
def elder():                                             # Ashe's: dark panelling, green damask, and the village's whole family tree
    s = R('elder', 5); s.parquet((150, 98, 66)); s.paper('damask', (62, 92, 82), (82, 118, 100)); s.dado((112, 70, 50), 116); s.beam(Y0, 7, DOAK); s.chimney(640, (150, 142, 134), 58)
    s.window(512, 82, 26, 30, (110, 72, 50), (166, 60, 58)); s.window(768, 82, 26, 30, (110, 72, 50), (166, 60, 58))
    def tree(q, w, h):
        q.rectangle([0, 0, w, h], fill=(222, 204, 160)); q.line([(w // 2, h), (w // 2, 6)], fill=(112, 78, 52), width=2)
        for i in range(5): y = h - 6 - i * 6; d = 4 + i * 2; q.line([(w // 2 - d, y - 4), (w // 2, y), (w // 2 + d, y - 4)], fill=(112, 78, 52)); [q.rectangle([w // 2 + k - 1, y - 6, w // 2 + k + 1, y - 4], fill=c) for k, c in ((-d, (120, 150, 90)), (d, (176, 92, 70)))]
    s.frame(330, 82, 26, 34, tree); s.frame(952, 82, 26, 34, tree, (180, 140, 70)); s.foot((78, 48, 38)); s.save((84, 54, 42), ((118, 104, 92), (124, 50, 50), (210, 160, 90)))
@room
def barn():                                              # the barn: posts and braces, daylight between the boards, hay
    s = R('barn', 6); s.boards((138, 102, 70), 10, .84, 1.08, .6); s.upright((150, 84, 62), 9, slit=.55); s.beam(Y0, 9, OAK); s.beam(110, 6, OAK)
    for x in (134, 226, 320, 414, 506): s.post(x, OAK, 10)
    for x in (134, 226, 320, 414): s.brace(x + 6, OAK, 1, 16); s.brace(x + 87, OAK, -1, 16)
    for (x, w) in ((276, 46), (460, 34)):
        for i in range(620): u, v = int(s.r.gauss(x, w * .38)), WB - int(abs(s.r.gauss(0, 9))); s.q.line([(u, v), (u + s.r.randrange(2, 6), v + s.r.choice((-1, 0, 1)))], fill=s.r.choice(((226, 190, 98), (196, 158, 74), (240, 212, 130), (170, 132, 62)))) if X0 < u < X1 - 6 else None
    s.lamp(546, 84); s.foot((82, 54, 40), 3); s.straw(150); s.straw(300, lump=(276, 160, 40, 8)); s.straw(260, lump=(460, 162, 32, 8)); s.save((92, 58, 44), ((112, 92, 76), (170, 134, 70), (214, 176, 98)))
@room
def stable():                                            # the companion stable: half doors down the wall, a name on every one
    s = R('stable', 7); s.bricks((166, 124, 92), 9, 19, lo=.92, hi=1.06, joint=.76); s.plaster((224, 208, 176)); s.beam(Y0, 8, OAK)
    for i, x in enumerate(range(250, 512, 44)):
        c = [(94, 132, 122), (178, 96, 74), (206, 164, 84), (104, 122, 160), (140, 112, 150), (120, 146, 92)][i % 6]; b = min(X1 - 4, x + 37); s.box(x - 2, 88, b + 2, WB - 1, (62, 42, 34)); s.box(x, 90, b, 116, (52, 38, 36))
        for k in range(14): s.box(x + 1 + k * 5 % 34, 112 - k % 4, min(b, x + 5 + k * 5 % 34), 113 - k % 4, (206, 168, 84))
        s.box(x, 116, b, WB - 1, c); s.box(x, 116, b, 117, mul(c, 1.25)); [s.box(u, 118, u, WB - 1, mul(c, .74)) for u in range(x + 7, b, 8)]; s.q.line([(x + 1, 145), (b - 1, 121)], fill=mul(c, 1.2), width=2); s.bev(x + 11, 93 - 14, x + 27, 86, (232, 212, 160))
    s.post(238, OAK, 10); s.post(134, OAK, 10); s.foot((92, 66, 50), 3); s.straw(130); s.save((92, 62, 46), ((118, 104, 92), (112, 132, 96), (204, 196, 140)))
@room
def guild():                                             # the Adventurers' Guild: logs, banners, a map of the way down
    s = R('guild', 8); s.boards((140, 96, 66), 10, .86, 1.06); s.lap((150, 100, 64), 11); s.beam(Y0, 8, DOAK); s.beam(128, 4, DOAK)
    for x in (134, 264, 376, 506): s.post(x, DOAK, 10)
    def sw(q, x, y): q.line([(x - 6, y + 10), (x + 6, y + 26)], fill=(236, 226, 200), width=2); q.line([(x + 6, y + 10), (x - 6, y + 26)], fill=(236, 226, 200), width=2); q.rectangle([x - 2, y + 16, x + 2, y + 20], fill=(240, 196, 92))
    def fl(q, x, y): q.polygon([(x, y + 8), (x + 6, y + 18), (x + 3, y + 26), (x - 3, y + 26), (x - 6, y + 18)], fill=(240, 196, 92)); q.polygon([(x, y + 15), (x + 3, y + 21), (x, y + 25), (x - 3, y + 21)], fill=(214, 92, 58))
    s.banner(600, 82, 26, 42, (62, 104, 100), sw); s.banner(680, 82, 26, 42, (168, 60, 54), fl); s.banner(980, 84, 20, 34, (62, 104, 100), fl)
    def mp(q, w, h):
        q.rectangle([0, 0, w, h], fill=(220, 194, 142)); p = [(w // 2, 2)]; [p.append((8 + (i * 17) % (w - 14), 4 + i * 4)) for i in range(1, 8)]; q.line(p, fill=(150, 72, 56)); [q.rectangle([a - 1, b - 1, a + 1, b + 1], fill=(92, 60, 44)) for a, b in p]; q.line([(w - 8, h - 7), (w - 3, h - 2)], fill=(190, 50, 44), width=2); q.line([(w - 3, h - 7), (w - 8, h - 2)], fill=(190, 50, 44), width=2)
    s.frame(822, 84, 42, 34, mp, (130, 88, 56)); s.lamp(318, 88); s.lamp(894, 88); s.foot((70, 46, 38), 5); s.save((76, 50, 40), ((118, 104, 92), (62, 104, 100), (214, 176, 98)))
@room
def cellar():                                            # the root cellar: dug by hand. Arches of field stone, roots coming through
    s = R('cellar', 9); s.flags((116, 106, 98), (10, 15), (13, 24), .80, 1.08, .52); s.stone((112, 102, 94), hs=(7, 11), ws=(10, 20)); q = s.q
    for cx in (192, 320, 448):
        q.pieslice([cx - 52, 78, cx + 52, 190], 180, 360, fill=(60, 52, 50)); q.pieslice([cx - 44, 86, cx + 44, 182], 180, 360, fill=(34, 28, 32)); s.box(cx - 44, 134, cx + 44, WB - 1, (34, 28, 32))
        for i in range(17): a = math.pi + i / 16 * math.pi; x, y = cx + 48 * math.cos(a), 134 + 52 * math.sin(a); s.bev(int(x - 5), int(y - 4), int(x + 5), int(y + 4), mul((146, 134, 120), s.r.uniform(.86, 1.08))) if y < WB else None
        for _ in range(26): x, y = cx + s.r.randrange(-40, 40), s.r.randrange(106, WB - 4); s.box(x, y, x + s.r.randrange(4, 9), y, (50, 42, 44))
    for x in range(X0 + 6, X1, 17):
        u, l = x, s.r.randrange(4, 26)
        for v in range(Y0, Y0 + l): u += s.r.choice((-1, 0, 0, 1)); s.box(u, v, u, v, (128, 92, 62) if v % 3 else (98, 70, 50))
    for _ in range(90): x = s.r.randrange(X0, X1 - 4); y = s.r.choice((s.r.randrange(Y0, 90), s.r.randrange(WB, Y1 - 3))); s.box(x, y, x + 2, y + 1, s.r.choice(((86, 112, 66), (70, 94, 60))))
    s.lamp(256 + 256 - 0, 92); s.lamp(768, 92); s.foot((66, 58, 56), 3); s.save((62, 54, 50), ((104, 96, 88), (92, 78, 58), (122, 102, 74)))
@room
def museum():                                            # the Curator's Hall: marble squares, pillars, gilt frames, a runner up the middle
    s = R('museum', 10); s.check((196, 188, 174), (164, 164, 164), 14); s.paper('damask', (110, 44, 54), (130, 58, 64)); s.dado((222, 212, 190), 128, w=32); s.box(X0, Y0, X1 - 1, Y0 + 7, (232, 222, 200)); s.box(X0, Y0 + 7, X1 - 1, Y0 + 7, (120, 104, 88)); [s.box(x, Y0 + 2, x + 3, Y0 + 5, (190, 176, 150)) for x in range(X0, X1, 7)]
    for x in (134, 224, 416, 506):
        s.box(x - 7, Y0, x + 6, WB - 1, (104, 90, 78)); s.box(x - 5, Y0, x + 4, WB - 1, (228, 218, 198)); s.box(x - 5, Y0, x - 4, WB - 1, (250, 244, 228)); s.box(x + 1, Y0, x + 1, WB - 1, (190, 178, 158)); s.box(x + 4, Y0, x + 4, WB - 1, (170, 156, 136)); s.bev(x - 9, Y0, x + 8, Y0 + 8, (240, 230, 208)); s.bev(x - 9, WB - 8, x + 8, WB - 1, (224, 212, 190))
    def dell(q, w, h):                                      # the valley, before the water
        for y in range(h + 1): q.line([(0, y), (w, y)], fill=mix((240, 178, 120), (250, 226, 170), y / h))
        q.ellipse([w * .62, 5, w * .62 + 9, 14], fill=(255, 246, 206)); q.polygon([(0, 26), (18, 10), (34, 24), (52, 8), (76, 26), (w, 20), (w, h), (0, h)], fill=(128, 108, 132)); q.polygon([(0, 30), (30, 22), (60, 30), (w, 24), (w, h), (0, h)], fill=(86, 118, 88)); q.polygon([(44, 30), (50, 30), (64, h), (38, h)], fill=(150, 196, 206)); [q.rectangle([x, 27, x + 3, 31], fill=(214, 150, 100)) for x in (12, 20, 70, 78)]
    s.frame(640, 82, 90, 38, dell); s.window(360, 82, 22, 36, (222, 212, 190), arch=True); s.window(920, 82, 22, 36, (222, 212, 190), arch=True); s.foot((196, 184, 162), 4)
    for y in range(WB + 30, Y1): s.box(297, y, 342, y, (146, 46, 52)); s.box(297, y, 299, y, (214, 168, 84)); s.box(340, y, 342, y, (214, 168, 84)); s.box(303, y, 303, y, (176, 74, 66)); s.box(336, y, 336, y, (176, 74, 66))
    s.box(297, WB + 30, 342, WB + 32, (214, 168, 84)); s.save((150, 136, 118), ((206, 196, 176), (146, 46, 52), (214, 168, 84)))
@room
def seedhouse():                                         # the Old Seed House: brick to the waist, whitewash flaking off it, a floor gone grey
    s = R('seedhouse', 11); s.boards((142, 122, 98), 8, .84, 1.06, .56); s.bricks((166, 112, 88), 6, 12, (X0, Y0, X1 - 1, WB - 1), .60); px = s.im.load()
    from math import sin
    for x in range(X0, X1):
        lim = 118 + 7 * sin(x * .06) + 5 * sin(x * .17 + 2) + 2 * sin(x * .7)
        for y in range(Y0, WB): 
            if y < lim and not (((x - 214) / 16) ** 2 + ((y - 98) / 9) ** 2 < 1 + .3 * sin(x)): px[x, y] = mul((214, 206, 180), .97 + .04 * ((x * 7 + y * 13) % 5) / 5) if y < lim - 1 else (150, 140, 118)
    s.beam(Y0, 8, ASH); s.post(134, ASH); s.post(506, ASH); s.foot((104, 84, 70), 3); s.straw(60); s.save((92, 76, 62))
@room
def observatory():                                       # Fenn's: dressed slate, brass, and the sky set into the floor
    s = R('observatory', 12, (13, 14, 22)); s.parquet((142, 100, 74)); s.stone((92, 96, 122), hs=(11, 13), ws=(22, 34)); s.box(X0, Y0, X1 - 1, Y0 + 5, (176, 132, 66)); s.box(X0, Y0, X1 - 1, Y0, (240, 200, 112)); s.box(X0, Y0 + 5, X1 - 1, Y0 + 5, (90, 62, 40)); [s.box(x, Y0 + 2, x + 1, Y0 + 3, (250, 222, 150)) for x in range(X0 + 6, X1, 16)]
    s.foot((60, 62, 84), 4); im = Image.new('RGBA', (240, 240)); q = ImageDraw.Draw(im); BR = (206, 162, 86, 255); q.ellipse([0, 0, 239, 239], fill=BR); q.ellipse([5, 5, 234, 234], fill=(46, 56, 96, 255)); q.ellipse([28, 28, 211, 211], outline=(120, 106, 90, 255), width=3)
    for i in range(12): a = i / 12 * math.tau; q.line([(120 + 92 * math.cos(a), 120 + 92 * math.sin(a)), (120 + 114 * math.cos(a), 120 + 114 * math.sin(a))], fill=BR, width=4)
    r = random.Random(4); st = [(r.randrange(50, 190), r.randrange(50, 190)) for _ in range(13)]
    for a, b in zip(st, st[1:7]): q.line([a, b], fill=(104, 120, 168, 255), width=3)
    for (x, y) in st: q.rectangle([x - 3, y - 3, x + 3, y + 3], fill=(240, 226, 170, 255))
    im = im.resize((168, 92), 0); s.im.paste(im, (236, 206), im); s.save((72, 74, 98), ((120, 116, 130), (46, 56, 96), (206, 162, 86)))

# ---- the nine front rooms you only see if you're asked in
@room
def hm_tolly():                                          # a boat shed with a bed in it
    s = R('hm_tolly', 21); s.boards((172, 146, 114), 9, .86, 1.06, .66); s.lap((150, 180, 184), 9); s.beam(Y0, 6, (196, 178, 146)); s.window(340, 84, 26, 28, (214, 200, 170), view='sea'); s.window(940, 84, 26, 28, (214, 200, 170), view='sea')
    for u in range(X0, X1): v = 78 + int(6 * math.sin((u - X0) / 48 * math.pi) ** 2); s.box(u, v, u, v, (206, 182, 130)); (s.bev(u - 3, v, u + 3, v + 6, [(206, 82, 66), (240, 226, 190), (236, 178, 74)][(u // 24) % 3]) if (u - X0) % 24 == 12 and not 146 < u < 194 and not 446 < u < 494 else None)
    s.foot((110, 138, 142)); s.save((122, 108, 88), ((150, 136, 112), (70, 120, 136), (214, 200, 160)))
@room
def hm_wren():
    s = R('hm_wren', 22); s.boards((158, 118, 76), 8); s.plaster((190, 206, 160)); s.beam(Y0, 7, OAK)
    for x in (134, 212, 292, 368, 430, 506): s.post(x, OAK, 7)
    s.brace(138, OAK, 1, 16); s.brace(502, OAK, -1, 16); s.chimney(660, (142, 138, 124), 50); s.window(376, 86, 26, 28, OAK, (232, 214, 170)); s.window(920, 86, 26, 28, OAK, (232, 214, 170))
    for i, u in enumerate((560, 580, 776, 800, 824)): s.bunch(u, 84, [((196, 150, 206), (220, 186, 226)), ((130, 164, 92), (164, 190, 110)), ((232, 190, 90), (246, 216, 130))][i % 3])
    s.foot((108, 122, 86)); s.save((92, 72, 50), ((118, 104, 92), (106, 138, 84), (206, 214, 150)))
@room
def hm_fenn():
    s = R('hm_fenn', 23); s.parquet((120, 82, 72)); s.paper('star', (70, 64, 108), (226, 200, 132)); s.dado((92, 60, 56), 122); s.beam(Y0, 6, DOAK); s.window(376, 80, 24, 30, (120, 84, 60), (120, 82, 140)); s.window(920, 80, 24, 30, (120, 84, 60), (120, 82, 140)); s.foot((66, 42, 42)); s.save((72, 50, 56), ((118, 104, 110), (84, 70, 124), (220, 188, 110)))
@room
def hm_bree():
    s = R('hm_bree', 24); s.boards((178, 132, 80), 9); s.paper('sprig', (244, 224, 158), (224, 132, 70)); s.dado((236, 232, 214), 124, flat=True); s.beam(Y0, 6, PINE); s.window(376, 84, 28, 28, (232, 228, 210), (112, 160, 190)); s.window(916, 84, 28, 28, (232, 228, 210), (112, 160, 190)); s.tiles(790, 36, (246, 240, 222), (206, 110, 72)); s.foot((206, 200, 180)); s.save((116, 84, 56), ((150, 134, 112), (206, 122, 72), (250, 220, 150)))
@room
def hm_marta():
    s = R('hm_marta', 25); s.check((190, 104, 76), (168, 88, 66), 12); s.paper('stripe', (246, 220, 186), (238, 198, 160)); s.dado((116, 142, 104), 126); s.beam(Y0, 6, OAK); s.window(376, 84, 28, 28, (240, 230, 206), (206, 78, 74)); s.window(900, 84, 28, 28, (240, 230, 206), (206, 78, 74)); s.tiles(800, 36, (244, 236, 214), (206, 92, 74)); s.box(320, 92, 384, 94, (112, 76, 50)); s.box(320, 92, 384, 92, (176, 126, 82))
    for i, u in enumerate(range(323, 382, 9)): c = [(196, 116, 70), (110, 116, 130), (214, 168, 84)][i % 3]; s.bev(u, 85 - i % 2 * 2, u + 6, 91, c); s.box(u + 2, 95, u + 3, 97, (90, 80, 84)); s.bev(u, 98, u + 6, 104, (124, 124, 138)) if i % 2 else None
    s.foot((84, 108, 78)); s.save((102, 70, 52), ((150, 134, 112), (206, 78, 74), (246, 226, 180)))
@room
def hm_brann():
    s = R('hm_brann', 26); s.flags((138, 124, 112), (12, 16), (18, 30), .86, 1.06, .62); s.stone((146, 128, 112), hs=(9, 13), ws=(14, 28)); s.beam(Y0, 9, DOAK); s.chimney(660, (120, 108, 104), 58)
    for x in (134, 506): s.post(x, DOAK, 12)
    s.window(400, 90, 24, 24, DOAK, (150, 84, 58)); s.window(910, 90, 24, 24, DOAK, (150, 84, 58)); s.foot((92, 78, 70), 5); s.save((72, 52, 44), ((120, 112, 104), (120, 66, 52), (190, 130, 80)))
@room
def hm_odo():
    s = R('hm_odo', 27); s.boards((124, 88, 66), 8, .88, 1.08); s.lap((66, 96, 124), 8, Y0, 121); s.dado((226, 226, 214), 122, flat=True); s.beam(Y0, 6, (222, 220, 206)); s.window(352, 82, 26, 28, (226, 224, 210), (206, 84, 70), 'sea'); s.window(560, 82, 26, 28, (226, 224, 210), (206, 84, 70), 'sea'); s.chimney(930, (178, 104, 82), 48, 'brick')
    s.foot((190, 192, 184)); s.save((84, 64, 54), ((136, 128, 118), (62, 92, 122), (228, 220, 190)))
@room
def hm_wick():
    s = R('hm_wick', 28); s.flags((168, 166, 150), (12, 16), (16, 28), .92, 1.05, .76); s.plaster((206, 226, 206)); s.dado((104, 146, 128), 126); s.beam(Y0, 6, ASH); s.chimney(668, (214, 210, 194), 48, 'plain'); s.window(340, 82, 24, 28, (220, 224, 208), (226, 200, 120)); s.window(954, 82, 24, 28, (220, 224, 208), (226, 200, 120))
    for i, u in enumerate((430, 464, 498, 532, 566, 760, 794, 828)): s.bunch(u, 84, [((112, 150, 88), (146, 176, 104)), ((206, 122, 130), (228, 158, 160)), ((164, 132, 196), (190, 164, 216))][i % 3])
    s.foot((78, 114, 100)); s.save((94, 88, 74), ((180, 176, 160), (104, 146, 128), (226, 220, 170)))
@room
def hm_pip():                                            # nothing in here matches, and all of it was free
    s = R('hm_pip', 29); y = WB; cs = [(160, 112, 74), (142, 104, 82), (176, 134, 88), (128, 96, 72)]
    for j, y in enumerate(range(WB, Y1, 9)):
        x = X0 - s.r.randrange(0, 40)
        while x < X1: w = s.r.randrange(30, 76); c = s.r.choice(cs); a, b, e = max(X0, x), min(X1 - 1, x + w - 1), min(Y1 - 1, y + 8); (s.box(a, y, b, e, mul(c, .6)), s.box(a, y, max(a, b - 1), e - 1, c), s.box(a, y, max(a, b - 1), y, mul(c, 1.1)), s.box(a + 1, y + 4, a + 1, y + 4, mul(c, .6))) if b >= X0 else None; x += w
    s.plaster((226, 206, 158))
    for a, b, k, c, d in ((X0, 200, 'stripe', (142, 176, 170), (164, 194, 184)), (200, 300, 'sprig', (240, 218, 166), (190, 96, 84)), (408, X1, 'star', (106, 116, 150), (240, 214, 140))):
        t = R('t', a); t.paper(k, c, d); s.im.paste(t.im.crop((a, Y0, b, WB)), (a, Y0)); s.box(b - 1, Y0, b, WB - 1, (110, 80, 56))
    s.beam(Y0, 7, PINE); s.window(380, 84, 26, 26, PINE, (206, 122, 72)); s.window(880, 84, 26, 26, PINE, (104, 150, 110)); s.foot((120, 86, 58)); s.save((98, 70, 50), ((130, 116, 98), (178, 96, 74), (110, 150, 140)))
@room
def inn():                                               # the Last Lamp: tarred beams, a big hearth, bottles, and a lamp over the fire
    s = R('inn', 41); s.boards((138, 92, 60), 9, .86, 1.08); s.plaster((214, 188, 142)); s.dado((104, 66, 46), 118); s.beam(Y0, 9, DOAK); s.chimney(760, (132, 118, 110), 66)
    for x in (134, 300, 506): s.post(x, DOAK, 9)
    s.window(640, 86, 26, 26, DOAK, (170, 70, 56)); s.window(896, 86, 26, 26, DOAK, (170, 70, 56))
    for y in (92, 106):                                    # bottles behind the bar
        s.box(180, y + 9, 286, y + 11, (70, 46, 36)); s.box(180, y + 9, 286, y + 9, (150, 104, 68))
        for i, u in enumerate(range(183, 284, 7)): c = ((96, 140, 92), (176, 112, 58), (120, 74, 60), (110, 136, 150), (190, 158, 84))[(i * 3 + y) % 5]; s.box(u, y + 2, u + 3, y + 8, mul(c, .8)); s.box(u, y + 2, u, y + 8, mul(c, 1.3)); s.box(u + 1, y - 1, u + 2, y + 1, mul(c, .7))
    s.lamp(330, 94); s.lamp(990, 94); s.foot((66, 42, 34), 5); s.save((74, 50, 40), ((118, 104, 92), (120, 60, 46), (214, 160, 80)))
for n, f in rooms.items():
    if not ONLY or n in ONLY: f()
