"""Stitch a --shot=atlasb --atlasbox=x,y,w,h sweep: places each screen where its camera was.
usage: python3 stitch_box.py <project dir> <out.png> x y w h [scale]"""
import sys, os, math
from PIL import Image
d, out = sys.argv[1], sys.argv[2]
x, y, w, h = map(float, sys.argv[3:7]); sc = float(sys.argv[7]) if len(sys.argv) > 7 else 0.3
im = Image.new("RGB", (int(w * sc), int(h * sc)), (20, 20, 20))
i = 0; cy = y + 360
while cy - 360 < y + h:
    cx = x + 640
    while cx - 640 < x + w:
        p = os.path.join(d, "shot_atlasb_%02d.png" % i); i += 1
        ccx, ccy = min(cx, x + w - 640), min(cy, y + h - 360)
        if os.path.exists(p):
            t = Image.open(p).convert("RGB").resize((int(1280 * sc), int(720 * sc)))
            im.paste(t, (int((ccx - 640 - x) * sc), int((ccy - 360 - y) * sc)))
        cx += 1280
    cy += 720
im.save(out); print(out, im.size)
