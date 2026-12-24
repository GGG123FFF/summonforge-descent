#!/usr/bin/env python3
"""A thin light rim round the card creatures that are too dark to read against a card (v3.6.1). Run after export_cards.py; running it
twice changes nothing (rim pixels are the ones with an alpha of exactly 151, and are taken off first).
python3 -I tools/bake_rims.py project/art"""
import sys, json, os
import numpy as np
from PIL import Image
A = sys.argv[1] + '/cards/'; C = json.load(open(A + 'cards.json'))['cards']; ALSO = {'dq_rex', 'dq_boulderback', 'dq_thornhorn'}
RIM = {'ember': (255, 196, 120), 'grove': (200, 232, 150), 'gloom': (196, 170, 255), 'dawn': (255, 236, 180), 'burrow': (255, 220, 160)}; done = []
for k, v in C.items():
    f = A + k + '.png'
    if v['art'].get('sheet') != 1 or not os.path.exists(f): continue
    a = np.asarray(Image.open(f).convert('RGBA')).copy(); a[a[..., 3] == 151] = 0; fh, fw = a.shape[0] // 4, a.shape[1] // 5; c = a[:fh, :fw]; m = c[..., 3] > 100
    if m.sum() < 20 or (np.mean((c[..., :3] @ [.3, .59, .11])[m] < 48) < .55 and k not in ALSO): continue
    n = max(1, round((np.ptp(np.nonzero(m.any(1))[0]) + 1) / 75)); col = RIM.get(v['f'], (240, 226, 190))
    for r in range(4):
        for q in range(5):
            s = a[r * fh:(r + 1) * fh, q * fw:(q + 1) * fw]; o = s[..., 3] > 100; g = o.copy()
            for _ in range(n): p = np.pad(g, 1); g = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
            s[g & ~o] = (*col, 151)
    Image.fromarray(a).save(f); done.append(k)
print(len(done), 'rimmed')
