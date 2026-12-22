#!/usr/bin/env python3
"""Dani on the villagers' own body and walk (v0.62): long black curls, black and white jacket, grey top, black
trousers, as in her original portrait sheet. Writes art/chars/npc_dani.png from hl_F100 (same 32px layout).
  python3 -I tools/bake_dani.py <project/art/chars>"""
import sys, collections
from PIL import Image
D = sys.argv[1]
src = Image.open(D + '/hl_F100.png').convert('RGBA')
out = Image.new('RGBA', (512, 256))
INK, HAIR, HI, CURL = (20, 14, 22), (34, 31, 38), (66, 62, 74), (48, 45, 54)
WHITE, GREY, BLACK, GREYD = (232, 230, 226), (150, 150, 158), (30, 28, 36), (112, 112, 122)

def is_hat(c): return c[3] and c[0] > c[2] + 45 and c[0] > 60 and not (c[0] > 235 and c[2] > 150) and c[1] < 200 and c[2] < 125
def is_under(c): return c[3] and 25 < c[0] < 80 and c[2] < 30 and c[0] > c[2] + 15   # the brim's shadow line
def is_navy(c): return c[3] and c[2] > 80 and c[2] > c[0] + 40 and c[1] < 90
def is_cyan(c): return c[3] and c[2] > 150 and c[1] > 120 and c[0] < 90
def is_skin(c): return c[3] and c[0] > 200 and c[1] > 140 and c[2] > 110

for blk in range(2):
    for d in range(4):
        for f in range(6 if blk == 0 else 4):
            ox, oy = f * 32, blk * 128 + d * 32
            im = src.crop((ox, oy, ox + 32, oy + 32)); p = im.load()
            hat = [(x, y) for y in range(32) for x in range(32) if is_hat(p[x, y])]
            if not hat: continue
            # the hat is the wide brown thing at the top: its rows run down to the brim
            rows = collections.Counter(y for _, y in hat); top = min(rows); brim = max(y for y in rows if rows[y] >= 9)
            if sum(is_under(p[x, brim + 1]) for x in range(32)) >= 5: brim += 1
            xs = [x for x, y in hat if y <= brim]; cx = (min(xs) + max(xs)) / 2.0
            o = Image.new('RGBA', (32, 32)); q = o.load()
            for y in range(32):
                for x in range(32):
                    c = p[x, y]
                    if c[3] and y > brim: q[x, y] = c
            def put(x, y, c):
                x = int(round(x))
                if 0 <= x < 32 and 0 <= y < 32: q[x, y] = c + (255,)
            feet = max(y for y in range(32) for x in range(32) if p[x, y][3])
            # clothes: the pattern is fixed to the body, so it travels with her instead of crawling
            waist = feet - 5
            for y in range(brim + 1, 32):
                for x in range(32):
                    c = p[x, y]
                    if not c[3]: continue
                    rx = int(x - cx + 40); ry = y - brim
                    jacket = WHITE if (rx * 3 + ry * 2) % 4 < 2 else BLACK
                    if is_cyan(c): q[x, y] = (GREY if d == 0 and abs(x - cx) < 1.6 else jacket) + (255,)
                    elif is_navy(c):
                        if y >= waist + 2: q[x, y] = (BLACK if (x + y) % 5 else (44, 42, 52)) + (255,)
                        elif d == 0 and abs(x - cx) < 1.6: q[x, y] = (GREY if y % 3 else GREYD) + (255,)
                        else: q[x, y] = jacket + (255,)
                    elif is_skin(c) and y > brim + 4 and y < waist + 1 and (d == 1 or abs(x - cx) > 2.4): q[x, y] = jacket + (255,)
                    elif y >= feet - 2 and is_skin(c): q[x, y] = BLACK + (255,)
            # the hair: a crown where the hat was, a parting, and curls down past the shoulders
            for y in range(top, brim + 1):
                t = (y - top) / float(max(1, brim - top)); w = [2.6, 4.0, 4.8, 5.4, 5.6, 5.8, 5.8, 5.8][min(7, int(t * 7.99))]
                for k in range(-8, 9):
                    if abs(k) <= w:
                        edge = abs(k) > w - 1 or y == top
                        put(cx + k, y, INK if edge else (HI if (k + y) % 5 == 0 and t > 0.15 and k < 3 else HAIR))
            if d in (0, 2, 3):      # forehead under the parting
                side = {0: 0, 2: 2, 3: -2}[d]
                for k in range(-2, 3):
                    put(cx + side + k, brim, (255, 236, 214))
                    if d == 0 and abs(k) < 2: put(cx + k, brim - 1, (244, 214, 186))
                if d == 0: put(cx - 2, brim, HAIR); put(cx + 2, brim, HAIR)
                else: put(cx + side * 2, brim, HAIR)
            length = 7 if d != 1 else 6
            for y in range(brim + 1, min(31, brim + 1 + length)):
                i = y - brim - 1; wob = [0, 1, 1, 0, 1, 1, 0, 1, 0][i % 9]
                if d == 1:
                    w = 5 + wob - (1 if i > 4 else 0)
                    for k in range(-w, w + 1): put(cx + k, y, INK if abs(k) == w or (i == length - 1 and k % 2) else (HI if (k * 3 + y * 2) % 7 == 0 else (CURL if (k + y) % 3 == 0 else HAIR)))
                else:
                    for s in (-1, 1):
                        back = (d == 2 and s == -1) or (d == 3 and s == 1)
                        if d != 0 and not back: continue
                        n = (3 if d == 0 else 5) if back or d == 0 else 1
                        for k in range(n):
                            x = cx + s * (5 + wob - k)
                            put(x, y, INK if k == 0 or i == length - 1 else (HI if (k + y) % 4 == 0 else HAIR))
            out.paste(o, (ox, oy))
out.save(D + '/npc_dani.png')
