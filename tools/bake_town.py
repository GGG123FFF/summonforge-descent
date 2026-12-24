#!/usr/bin/env python3
"""Lower Town's first bell (v3.2): art/town.png (tn_bell as it came up, sat in the mud, tn_frame hung by the bridge, and their
rects in art/atlas.json) and art/sfx/bell_low.ogg, the Bell House bell a fourth down with the river still in it.
  python3 -I tools/bake_town.py <project/art>"""
import sys, json, subprocess
import numpy as np
from PIL import Image, ImageDraw
OUT = sys.argv[1]
O = (34, 24, 26, 255); W_ = [(66, 42, 30, 255), (104, 66, 42, 255), (146, 96, 58, 255), (188, 132, 82, 255)]; ST = [(74, 74, 82, 255), (112, 112, 120, 255), (156, 156, 160, 255)]
BR = [(52, 60, 50, 255), (92, 96, 60, 255), (142, 124, 62, 255), (192, 160, 78, 255), (244, 218, 142, 255)]; VG = [(48, 116, 98, 255), (84, 160, 132, 255)]
def half(w, h): im = Image.new('RGBA', (w, h)); return im, ImageDraw.Draw(im)
def x2(im): return im.resize((im.width * 2, im.height * 2), Image.NEAREST)
def bell(green):
    """25 x 27: a deep-shouldered bell, lit from the left, with a band of lettering"""
    im, q = half(25, 27)
    q.rectangle([10, 0, 14, 3], fill=BR[2], outline=O); q.rectangle([12, 2, 12, 3], fill=O)
    half_w = [4, 6, 7, 7, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9, 10, 10, 10, 11, 11, 12, 12]
    for i, h in enumerate(half_w):
        y = 4 + i
        for x in range(12 - h, 13 + h):
            u = (x - 12 + h) / (2 * h); k = 3 if u < .2 else 4 if u < .34 else 3 if u < .55 else 2 if u < .8 else 1
            if i in (6, 13): k = max(0, k - 1)
            q.point((x, y), fill=BR[k])
        q.point((12 - h, y), fill=O); q.point((12 + h, y), fill=O)
    q.line([(8, 4), (16, 4)], fill=O); q.line([(0, 25), (24, 25)], fill=O); q.rectangle([11, 25, 13, 26], fill=BR[1], outline=O)
    for x in (6, 8, 9, 11, 13, 14, 16, 18): q.line([(x, 13), (x, 14)], fill=BR[1])
    if green:
        r = np.random.RandomState(4)
        for cx, cy, n in ((7, 21, 16), (17, 9, 12), (20, 19, 14), (12, 5, 7)):      # patches of verdigris, running down
            for _ in range(n):
                x, y = cx + r.randint(-2, 3), cy + r.randint(-2, 4)
                if 0 <= x < 25 and y < 25 and im.getpixel((x, y)) not in (O, (0, 0, 0, 0)): q.point((x, y), fill=VG[int(x < cx)])
    return im
spr = {}
im, q = half(37, 31)
q.ellipse([0, 20, 36, 30], fill=(74, 58, 40, 255)); q.ellipse([2, 21, 34, 28], fill=(104, 82, 54, 255)); im.alpha_composite(bell(True), (6, 0))
q.chord([3, 20, 33, 30], 0, 180, fill=(104, 82, 54, 255)); q.arc([3, 20, 33, 30], 10, 170, fill=(74, 58, 40, 255))
for x, y in ((9, 27), (15, 28), (22, 28), (28, 26)): q.point((x, y), fill=(140, 112, 76, 255)); q.point((x + 1, y), fill=(140, 112, 76, 255))
spr['tn_bell'] = x2(im)
# a lych-gate for one: two posts on stone feet, a beam, a shingled roof
im, q = half(50, 62)
for x in (6, 39):
    q.rectangle([x, 14, x + 4, 57], fill=W_[1], outline=O); q.line([(x + 1, 15), (x + 1, 56)], fill=W_[3]); q.line([(x + 2, 15), (x + 2, 56)], fill=W_[2])
    q.rectangle([x - 3, 54, x + 7, 61], fill=ST[1], outline=O); q.line([(x - 2, 55), (x + 6, 55)], fill=ST[2]); q.line([(x - 2, 60), (x + 6, 60)], fill=ST[0])
q.rectangle([4, 15, 45, 19], fill=W_[2], outline=O); q.line([(5, 16), (44, 16)], fill=W_[3])
q.line([(11, 27), (18, 20)], fill=O, width=3); q.line([(38, 27), (31, 20)], fill=O, width=3); q.line([(11, 26), (17, 20)], fill=W_[2]); q.line([(38, 26), (32, 20)], fill=W_[1])
RF = [(96, 48, 40, 255), (134, 66, 50, 255), (170, 90, 62, 255), (204, 122, 80, 255)]
q.polygon([(9, 2), (40, 2), (49, 14), (0, 14)], fill=RF[1], outline=O)
for r_, y in enumerate((4, 7, 10)):
    a = 9 - (y - 2) * .75; e = 40 + (y - 2) * .75
    for x in range(int(a) + 1, int(e)):
        q.point((x, y), fill=RF[3 if x < 18 else 2]); q.point((x, y + 2), fill=RF[0])
        if (x + r_ * 2) % 5 == 0: q.line([(x, y), (x, y + 2)], fill=RF[0])
q.line([(9, 2), (40, 2)], fill=RF[3])
im.alpha_composite(bell(False), (13, 20))
q.line([(25, 46), (25, 54)], fill=(196, 176, 134, 255)); q.rectangle([24, 52, 26, 56], fill=(176, 72, 70, 255))
spr['tn_frame'] = x2(im)
sheet = Image.new('RGBA', (sum(s.width + 2 for s in spr.values()), max(s.height for s in spr.values()))); x = 0
p = OUT + '/atlas.json'; at = json.load(open(p))
for k, s in spr.items(): sheet.paste(s, (x, 0)); at[k] = {'f': 'town.png', 'r': [x, 0, s.width, s.height]}; x += s.width + 2
sheet.save(OUT + '/town.png'); json.dump(at, open(p, 'w'), separators=(',', ':'))
SR = 44100; t = np.arange(int(SR * 4.2)) / SR
s = sum(a * np.sin(2 * np.pi * f * t + i) * np.exp(-t / u) for i, (f, u, a) in enumerate(((147, 2.4, .5), (294, 2.0, 1), (296.2, 1.9, .5), (350, 1.3, .45), (441, 1.0, .5), (588, .8, .4), (884, .45, .22), (1230, .22, .12))))
s *= np.minimum(1, t / .006) * (1 + .10 * np.sin(2 * np.pi * 2.1 * t)) * np.minimum(1, (4.2 - t) / .4); s = s / np.abs(s).max() * .32
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', OUT + '/sfx/bell_low.ogg'], input=s.astype('<f4').tobytes(), check=True)
