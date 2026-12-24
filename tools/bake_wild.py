#!/usr/bin/env python3
"""Bakes the wild animals (v2.9): art/an/wl_*.png and their rows in art/an.json, from the Farm RPG pack's Animals/Forest and
Animals/Beach. A sheet is blocks of four rows (down, up, right, left), a block for each of STATES, so Art.animal can draw the
first four for the journal and Art.wild draws them all.   python3 -I tools/bake_wild.py <.../Animals/Forest> project/art"""
import sys, json
import numpy as np
from PIL import Image
SRC, OUT = sys.argv[1:3]
STATES = ['walk', 'idle', 'eat', 'sleep', 'run', 'call']
flip = lambda i: i.transpose(Image.FLIP_LEFT_RIGHT)
def load(p): return Image.open(SRC + '/' + p).convert('RGBA')
def cells(im, s, row, cols): return [im.crop((c * s, row * s, c * s + s, row * s + s)) for c in cols]
def ground(fr):                                   # feet on the bottom row of the cell, whatever the pack left under them
    b = max((f.getbbox() or (0, 0, 0, f.height))[3] for f in fr); return [f.transform(f.size, Image.AFFINE, (1, 0, 0, 0, 1, b - f.height)) for f in fr]
def sheet(name, s, st, left=True, tint=None):     # st: state -> (side, down, up), each a list of frames; None borrows the side
    n = max(len(f) for t in st.values() for f in t if f); im = Image.new('RGBA', (n * s, len(STATES) * 4 * s)); na = []
    for b, k in enumerate(STATES):
        side, dn, up = st.get(k) or st['idle']; side = ground(side); r, l = ([flip(f) for f in side], side) if left else (side, [flip(f) for f in side])
        dn = ground(dn) if dn else l; up = ground(up) if up else r; na.append(len(side))
        for d, fr in enumerate((dn, up, r, l)):
            fr = [fr[i % len(fr)] for i in range(len(side))]
            for i, f in enumerate(fr): im.paste(f, (i * s, (b * 4 + d) * s))
    if tint: im = tint(im)
    im.save('%s/an/%s.png' % (OUT, name)); info[name] = {'fw': s, 'fh': s, 'na': na}; print(name, im.size, na)
info = {}
def deer(sex):
    f = lambda n: load('Deer/%s/%s.png' % (sex, n)); w, i, e, g, r, z = f('Walk'), f('Idle'), f('eat'), f('getting ready to eat'), f('Run' if sex == 'Male' else 'run'), f('Sleep' if sex == 'Male' else 'sleep')
    t = lambda im, c: tuple(cells(im, 32, y, c) for y in (0, 1, 2))
    gz = cells(g, 32, 0, (1, 1, 2, 2)); gd = cells(g, 32, 1, (1, 1, 2, 2))
    return {'walk': t(w, range(4)), 'idle': t(i, range(2)), 'eat': (gz, gd, None), 'sleep': (cells(z, 32, 0, range(2)), None, None), 'run': t(r, range(4)), 'call': (cells(i, 32, 0, (0, 0)), cells(i, 32, 1, (0, 0)), None)}
def pale(im):                                     # the white hart: the same animal, moonlit
    a = np.asarray(im).astype('float32').copy(); l = a[..., 0] * .5 + a[..., 1] * .4 + a[..., 2] * .1; x = [0, 40, 80, 120, 180, 255]
    P = [(54, 60, 92), (92, 100, 140), (190, 200, 226), (226, 234, 248), (246, 250, 255), (255, 255, 255)]
    for k in range(3): a[..., k] = np.interp(l, x, [p[k] for p in P])
    return Image.fromarray(a.astype('uint8'))
sheet('wl_doe', 32, deer('Female')); sheet('wl_buck', 32, deer('Male')); sheet('wl_hart', 32, deer('Male'), tint=pale)
for n, f in (('wl_fox', 'Fox/Red Fox.png'), ('wl_snowfox', 'Fox/White Fox.png')):
    m = load(f); R = lambda y, c=range(4): cells(m, 32, y, c)
    sheet(n, 32, {'walk': (R(0), R(1), R(2)), 'idle': (R(3, (3, 3, 2, 3)), R(4, (3, 3, 2, 3)), None), 'eat': (R(3, (1, 0)), R(4, (1, 0)), None), 'sleep': (R(5), None, None), 'run': (R(0), R(1), R(2)), 'call': (R(3, (0, 1)), None, None)})
for n, f in (('wl_hare', 'Rabbit/Rabbit Brown.png'), ('wl_hareb', 'Rabbit/Rabbit Blonde.png')):
    m = load(f); R = lambda y, c=range(4): cells(m, 16, y, c)
    sheet(n, 16, {'walk': (R(3), R(4), R(5)), 'idle': (R(0), R(1), R(2)), 'eat': (R(6), R(7), R(8)), 'sleep': (R(9, (2, 2)), None, None), 'run': (R(3), R(4), R(5)), 'call': (R(9, (0, 0)), R(10, (0, 0)), None)})
m = load('Crow/Crow.png'); R = lambda y, c: cells(m, 32, y, c)
sheet('wl_crow', 32, {'walk': (R(0, (0, 1)), None, None), 'idle': (R(1, (0, 0)), None, None), 'eat': (R(0, (0, 1, 2, 3, 4, 3)), None, None), 'sleep': (R(1, (0,)), None, None), 'run': (R(2, range(5)), None, None), 'call': (R(0, (0, 1)), None, None)})
m = load('Beach/seagull.png'); R = lambda y, c=range(4): cells(m, 16, y, c)
sheet('wl_gull', 16, {'walk': (R(0), None, None), 'idle': (R(2), None, None), 'eat': (R(4, (0, 1, 2, 1)), None, None), 'sleep': (R(2, (3, 3)), None, None), 'run': (R(1), None, None), 'call': (R(3), None, None)})
m = load('Frog/Frogs-Sheet.png'); R = lambda y, c: cells(m, 16, y, c)
sheet('wl_frog', 16, {'walk': (R(1, range(8)), R(0, range(8)), R(2, range(8))), 'idle': (R(4, range(4)), R(3, range(4)), None), 'eat': (R(4, range(4)), R(3, range(4)), None), 'sleep': (R(4, (1, 1)), None, None), 'run': (R(1, range(8)), R(0, range(8)), R(2, range(8))), 'call': (R(5, range(6)), None, None)})
w, i, z = load('Turttle/Green/Walk.png'), load('Turttle/Green/Idle.png'), load('Turttle/Green/Sleep, hide.png'); T = lambda im, c: tuple(cells(im, 32, y, c) for y in range(3))
sheet('wl_turtle', 32, {'walk': T(w, range(4)), 'idle': T(i, range(2)), 'eat': T(i, range(2)), 'sleep': T(z, (3, 3)), 'run': T(w, range(4)), 'call': T(z, (0, 1, 2, 3))}, left=False)
p = OUT + '/an.json'; d = json.load(open(p)); d = {k: v for k, v in d.items() if not k.startswith('wl_')}; d.update(info); json.dump(d, open(p, 'w'), separators=(',', ':'))
# the nine for the niches in the hart's hall, carved: art/wl_stone.png, 32 to a cell, in NOTE_ORDER
ST = np.array([(24, 32, 32), (58, 72, 66), (104, 120, 104), (150, 164, 138), (196, 206, 172), (236, 238, 208)], 'float32'); o = Image.new('RGBA', (32 * 9, 32))
for i, (n, blk, row) in enumerate((('doe', 1, 2), ('buck', 1, 2), ('hare', 5, 0), ('fox', 1, 0), ('snowfox', 1, 2), ('crow', 1, 2), ('frog', 1, 0), ('gull', 5, 2), ('turtle', 1, 2))):
    im = Image.open('%s/an/wl_%s.png' % (OUT, n)); s = info['wl_' + n]['fw']; c = im.crop((0, (blk * 4 + row) * s, s, (blk * 4 + row + 1) * s)); a = np.asarray(c).astype('float32').copy(); a[a[..., 3] < 200] = 0; l = a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11; m = a[..., 3] > 0; lo, hi = np.percentile(l[m], (4, 96)); t = np.clip((l - lo) / max(1, hi - lo), 0, 1) * 4.6
    for k in range(3): a[..., k] = np.interp(t, range(6), ST[:, k])
    b = Image.fromarray(a.astype('uint8')); bb = b.getbbox(); b = b.crop(bb); o.paste(b, (i * 32 + 16 - b.width // 2, 32 - b.height))
o.save(OUT + '/wl_stone.png')
