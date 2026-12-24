#!/usr/bin/env python3
"""Ground that looks open and isn't. Lays world.tscn's --walkmask=<dir> pictures over the half-size sweeps in the same folder
(tools/sweep_zone.sh <room> <w> <h> <dir>/<room>.png 0.5): red is ground you can't stand on.
It also learns what walkable ground looks like in each place and prints the biggest shut-off patches that look the same.
  python3 -I tools/walkmap.py <dir>  -> <dir>/<place>_walk.png"""
import sys, glob, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
D = sys.argv[1]
for m in sorted(glob.glob(D + '/*_mask.png')):
    n = os.path.basename(m)[:-9]; p = '%s/%s.png' % (D, n)
    if not os.path.exists(p): print('no picture of', n); continue
    k = np.asarray(Image.open(m)) > 128; h, w = k.shape; a = np.asarray(Image.open(p).convert('RGB').resize((w * 4, h * 4), Image.BOX)).astype('float32')
    c = a.reshape(h, 4, w, 4, 3); mean = c.mean((1, 3)); dev = c.std((1, 3)).mean(-1)
    # colours seen underfoot, well inside open ground
    inn = nd.binary_erosion(k, iterations=2); q = (mean // 12).astype(int); key = q[..., 0] * 1024 + q[..., 1] * 32 + q[..., 2]
    ks, ct = np.unique(key[inn], return_counts=True); good = ks[ct > max(4, inn.sum() * .0008)]
    like = np.isin(key, good) & (dev < np.percentile(dev[inn], 85)) & ~k
    sm = nd.uniform_filter(like.astype('float32'), 5) > .62
    lab, c_ = nd.label(sm); big = sorted(((int((lab == i + 1).sum()), nd.center_of_mass(lab == i + 1)) for i in range(c_)), reverse=True)[:8] if c_ else []
    for s, (y, x) in big:
        if s >= 14: print('%-8s %5d cells round (%d, %d)' % (n, s, x * 8 + 4, y * 8 + 4))
    a = a.copy(); r = np.kron(~k, np.ones((4, 4), bool)); a[r] = a[r] * .6 + np.array([255, 30, 30]) * .4
    y_ = np.kron(sm, np.ones((4, 4), bool)); a[y_] = a[y_] * .4 + np.array([255, 240, 0]) * .6
    Image.fromarray(a.clip(0, 255).astype('uint8')).save('%s/%s_walk.png' % (D, n))
