#!/usr/bin/env python3
"""A one-pixel light edge for every foe's sheet, kept apart from it (v4.3): art/mon/rim_<key>.png, white, drawn under the foe in the
floor's own colour by Art.mon(..., rim). Darker creatures get a stronger one. python3 -I tools/bake_foe_rims.py project/art"""
import sys, json, os
import numpy as np
from PIL import Image
A = sys.argv[1] + '/'; D = json.load(open(A + 'mon.json')); n = 0
BLOW = {'tr_bloodB': 3, 'tr_demonD': 7, 'tr_demonA': 4, 'tr_demonC': 3, 'tr_demonE': 5, 'tr_bknightC': 5, 'tf_gob_spear': 2, 'tf_gob_archer': 3}      # where the sum gets it wrong: by eye
for k, v in D.items():
    f = A + 'mon/' + k + '.png'
    if not os.path.exists(f): continue
    a = np.asarray(Image.open(f).convert('RGBA')); fw, fh = int(v['fw']), int(v['fh']); out = np.zeros_like(a); m = a[..., 3] > 100
    dark = float(np.mean(a[..., :3][m] @ [.3, .59, .11])) if m.any() else 128.0; al = int(np.clip(235 - (dark - 40) * 1.7, 95, 235))
    for y in range(0, a.shape[0] - fh + 1, fh):
        for x in range(0, a.shape[1] - fw + 1, fw):
            o = m[y:y + fh, x:x + fw]; p = np.pad(o, 1); g = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
            out[y:y + fh, x:x + fw][g & ~o] = (255, 255, 255, al)
    rows = a.shape[0] // fh; r = 16 if rows >= 20 else 4; ext = []      # five kinds of row (walk, idle, hurt, die, attack), and the tr_ sheets have four facings of each
    for c in range(int(v['na'][4])):
        q = m[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw]; w = np.nonzero(q.any(0))[0]; ext.append(int(q.sum()) + (int(np.ptp(w)) * 6 if len(w) else 0))
    v['hit'] = next(i for i, e in enumerate(ext) if e >= max(ext) * .97) if len(ext) > 1 else 0; v['up'] = 4 if rows >= 20 else 1
    v['hit'] = BLOW.get(k, 2 if 'slime_' in k and k.startswith('tf_') else v['hit'])
    assert min(ext) > 0, (k, ext)
    Image.fromarray(out).save(A + 'mon/rim_' + k + '.png', optimize=True); n += 1; print('%-20s dark %5.1f  edge %d  blow %d of %d' % (k, dark, al, v['hit'], v['na'][4]))
json.dump(D, open(A + 'mon.json', 'w')); print(n, 'sheets')
