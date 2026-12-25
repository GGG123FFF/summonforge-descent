#!/usr/bin/env python3
"""A hat of their own for the five villagers who wear the farmer's straw one (v0.62), so nobody in the square is
taken for you. Same sheet, same walk: only the straw's browns change. Writes art/chars/npc_<id>.png.
  python3 -I tools/bake_folk.py <project/art/chars>"""
import sys
from PIL import Image
D = sys.argv[1]
# id: (sheet, hat from dark to light, band)
WHO = {"fenn": ("hl_M200", [(38, 22, 48), (84, 52, 104), (120, 80, 146), (160, 120, 184)], (226, 196, 110)),
       "bree": ("hl_F100", [(20, 38, 24), (48, 88, 52), (76, 124, 70), (118, 162, 92)], (196, 142, 74)),
       "odo": ("hl_M121", [(16, 22, 40), (34, 50, 88), (52, 78, 126), (88, 122, 170)], (232, 230, 222)),
       "wren": ("hl_F213", [(96, 74, 30), (206, 176, 96), (236, 212, 136), (252, 238, 186)], (92, 132, 74)),
       "pip": ("hl_M310", [(44, 18, 18), (104, 34, 36), (148, 52, 48), (190, 88, 70)], (58, 48, 46))}

def straw(c): return c[3] and c[0] > c[2] + 14 and c[0] >= c[1] and not (c[0] > 235 and c[2] > 140)

for who, (sheet, ramp, band) in WHO.items():
    im = Image.open(D + '/%s.png' % sheet).convert('RGBA').copy()      # (v4.4: every row, not only walk and idle, so they can work)
    p = im.load()
    seen = {}
    for by in range(0, im.height, 32):
        for bx in range(0, 512, 32):
            pts = [(x, y) for y in range(by, by + 32) for x in range(bx, bx + 32) if p[x, y][3]]
            if not pts: continue
            top = min(y for _, y in pts)
            # the hat is the top of the figure down to the row under the widest straw row (the brim and its shadow)
            rows = {y: sum(1 for x in range(bx, bx + 32) if straw(p[x, y])) for y in range(top, min(top + 9, by + 32))}
            brim = max(rows, key=lambda y: (rows[y], y))
            for y in range(top, min(brim + 2, by + 32)):
                for x in range(bx, bx + 32):
                    c = p[x, y]
                    if not straw(c): continue
                    if y > brim and c[0] > 90: continue           # hair under the brim keeps its colour
                    lum = c[0] * 0.5 + c[1] * 0.4 + c[2] * 0.1
                    is_band = c[0] > 120 and c[1] < 95
                    n = band if is_band else ramp[0 if lum < 62 else 1 if lum < 122 else 2 if lum < 168 else 3]
                    seen[c[:3]] = n
                    p[x, y] = n + (255,)
    im.save(D + '/npc_%s.png' % who)
    print(who, seen)

# the Saltmarket's three (v1.6): the same walk, with the straw brim taken in to make a wrapped scarf
WRAP = {"sefa": ("hl_F321", [(10, 44, 54), (22, 96, 108), (44, 148, 150), (112, 206, 194)], (252, 214, 110)),
        "idra": ("hl_F410", [(60, 16, 30), (140, 36, 50), (190, 62, 62), (232, 118, 88)], (252, 214, 110)),
        "haddo": ("hl_M412", [(84, 64, 44), (196, 176, 138), (232, 218, 186), (255, 250, 232)], (60, 110, 160))}
for who, (sheet, ramp, band) in WRAP.items():
    im = Image.open(D + '/%s.png' % sheet).convert('RGBA').crop((0, 0, 512, 256)).copy(); p = im.load()
    for by in range(0, 256, 32):
        for bx in range(0, 512, 32):
            ys = [y for y in range(by, by + 32) if any(p[x, y][3] for x in range(bx, bx + 32))]
            if not ys: continue
            top = ys[0]; rows = {y: sum(1 for x in range(bx, bx + 32) if straw(p[x, y])) for y in range(top, min(top + 9, by + 32))}
            brim = max(rows, key=lambda y: (rows[y], y)); xs = [x for x in range(bx, bx + 32) if p[x, brim][3]]; mid = (min(xs) + max(xs)) / 2.0
            for y in range(top, min(brim + 3, by + 32)):
                for x in range(bx, bx + 32):
                    c = p[x, y]
                    if not c[3]: continue
                    if y >= brim - 1 and abs(x - mid) > 6.4 and (straw(c) or max(c[:3]) < 70) and y <= brim + 1: p[x, y] = (0, 0, 0, 0); continue
                    if not straw(c) or (y > brim and c[0] > 90): continue
                    lum = c[0] * 0.5 + c[1] * 0.4 + c[2] * 0.1
                    p[x, y] = (band if y == brim - 1 else ramp[0 if lum < 62 else 1 if lum < 122 else 2 if lum < 168 else 3]) + (255,)
            for y in (brim - 1, brim):           # an outline where the brim was
                row = [x for x in range(bx, bx + 32) if p[x, y][3]]
                if row: p[row[0], y] = p[row[-1], y] = (34, 24, 34, 255)
    im.save(D + '/npc_%s.png' % who)
