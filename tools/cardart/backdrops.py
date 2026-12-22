#!/usr/bin/env python3
# Wide table backdrops, one per faction, from Ansimuz's CC0 environments at their own pixel size (427x240, or a little smaller, shown about three times bigger).
# Usage: backdrops.py <Ansimuz "Assets" dir> <out dir>
import sys, os, glob
from PIL import Image, ImageEnhance
L, OUT = sys.argv[1:3]; GE = L+'/Gothicvania/Environments/'; os.makedirs(OUT, exist_ok=True); W, H = 427, 240
def ld(p): return Image.open(p).convert('RGBA')
def tiled(ps, base=(10, 16, 24)):
    o = Image.new('RGBA', (W, H), base+(255,))
    for p, x, y in ps:
        im = ld(p); x = x % im.width-im.width
        while x < W: o.alpha_composite(im, (max(0, x), max(0, y)), (max(0, -x), max(0, -y))) if x+im.width > 0 else None; x += im.width
    return o
def crop(p, x, y, w=W, h=H): return ld(p).crop((x, y, x+w, y+h))
R = GE+'forest-road-background/PNG/'; HF = GE+'HauntedForest/Layers/'
B = {
 'ember': crop(GE+'lava-background/Preview.png', 2, 0),
 'grove': tiled([(R+f, 20, 0) for f in ('back.png', 'middle.png', 'front.png')]).crop((14, 0, 412, 224)),
 'gloom': tiled([(HF+'back.png', 0, 0), (HF+'middle.png', 60, 0)], (58, 26, 84)),
 'dawn': crop(GE+'Old-dark-Castle-tileset-Files/PNG/preview-old-dark-castle-interior-tileset.png', 520, 40),
 'burrow': crop(GE+'Day-Platformer/preview-day-platformer.png', 18, 70),
 'valley': crop(GE+'country-platform-files/country-platform-preview.png', 25, 24, 355, 200),
}
for k, im in B.items(): im.convert('RGB').save(f'{OUT}/{k}.png')
