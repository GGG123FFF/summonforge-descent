"""Stitch the --shot=atlasb sweep (shot_atlasb_NN.png, a grid of 1280x720 screens) into one overworld map.
usage: python3 stitch_atlas.py <project dir> <out.png> <world W> <world H> [scale]"""
import sys, os, math
from PIL import Image
d, out, W, H = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
sc = float(sys.argv[5]) if len(sys.argv) > 5 else 0.25
cols, rows = math.ceil(W / 1280), math.ceil(H / 720)
im = Image.new("RGB", (int(cols * 1280 * sc), int(rows * 720 * sc)), (20, 20, 20))
for r in range(rows):
    for c in range(cols):
        p = os.path.join(d, "shot_atlasb_%02d.png" % (r * cols + c))
        if not os.path.exists(p): continue
        t = Image.open(p).convert("RGB").resize((int(1280 * sc), int(720 * sc)))
        im.paste(t, (int(c * 1280 * sc), int(r * 720 * sc)))
im.save(out)
print(out, im.size)
