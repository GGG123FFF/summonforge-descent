#!/usr/bin/env python3
"""Working poses for the villagers whose sheets only walk and stand (v4.4). They're the farmer's body in their own colours
under a head of their own, so each pose is the matching farmer frame with the head swapped, moved by as much as the farmer's moves.
Brann isn't here: he's a bigger man, and no other sheet has his body.
  python3 -I tools/bake_work.py <project/art/chars>"""
import sys, glob, os
from PIL import Image
D = sys.argv[1]
WANT = {k: [6, 10, 14, 15] for k in ("marta", "wick", "tolly", "ashe")}      # rows of the sheet (project/art.gd: hero_act)
PET = [2, 2, 3, 3]      # the stroking row only has two facings: right twice, then left twice
N = {6: 6, 14: 3, 10: 4, 15: 4}
def cell(im, b, d, c): return im.crop((c * 32, b * 128 + d * 32, c * 32 + 32, b * 128 + d * 32 + 32))
def px(im): p = im.load(); return {(x, y): p[x, y] for y in range(32) for x in range(32) if p[x, y][3]}
sheets = {os.path.basename(f)[:-4]: Image.open(f).convert('RGBA') for f in sorted(glob.glob(D + '/hl_*.png'))}

def neck(a, b):      # the first row from the bottom where two people with the same body stop matching, plus one
    for y in range(31, 0, -1):
        if any(a.get((x, y)) != b.get((x, y)) for x in range(32)): return y + 1
    return 0

for who, blks in WANT.items():
    path = D + '/npc_%s.png' % who; im = Image.open(path).convert('RGBA')
    me = {d: px(cell(im, 1, d, 0)) for d in range(4)}
    best = min(sheets, key=lambda k: sum(neck(me[d], px(cell(sheets[k], 1, d, 0))) for d in range(4)))
    sh = sheets[best]; nk = {d: neck(me[d], px(cell(sh, 1, d, 0))) for d in range(4)}
    print(who, 'wears', best, 'necks', nk)
    for b in blks:
        for d in range(4):
            hd = PET[d] if b == 14 else d
            base = px(cell(sh, 1, hd, 0)); n = nk[hd]
            head = {k: v for k, v in base.items() if k[1] < n}; mine = {k: v for k, v in me[hd].items() if k[1] < n}
            for c in range(N[b]):
                fr = px(cell(sh, b, d, c))
                dx, dy = max(((dx, dy) for dy in range(-8, 9) for dx in range(-6, 7)), key=lambda o: (sum(1 for (x, y), v in head.items() if fr.get((x + o[0], y + o[1])) == v), -abs(o[0]) - abs(o[1])))
                was = {(x + dx, y + dy): v for (x, y), v in head.items()}
                out = {(x + dx, y + dy): v for (x, y), v in mine.items()}
                # what isn't the old head goes over the new one: the body, and an arm lifted in front of the face
                rest = {k: v for k, v in fr.items() if k not in was}
                over = {k for k, v in fr.items() if k in was and was[k] != v}
                grown = True
                while grown:
                    add = {k for k in over if any((k[0] + i, k[1] + j) in rest for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
                    for k in add: rest[k] = fr[k]
                    over -= add; grown = bool(add)
                out.update(rest)
                t = Image.new('RGBA', (32, 32)); q = t.load()
                for (x, y), v in out.items():
                    if 0 <= x < 32 and 0 <= y < 32: q[x, y] = v
                im.paste(t, (c * 32, b * 128 + d * 32))
    im.save(path)
