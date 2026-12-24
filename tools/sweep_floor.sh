#!/bin/bash
# A whole dungeon floor as one picture: GODOT=<engine> tools/sweep_floor.sh <out.png> <scale> <args>    (needs a renderer)
#   args: --deepshot=N (Descent)  --mineshot=N (Old Mine)  "--fl=N --foes" (a guardian's room)  "--land=N --foes"
O=$1; S=$2; shift 2; cd "$(dirname "$0")/../project"; rm -f shot_sw_*.png
timeout 120 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --path . res://combat.tscn -- "$@" --sweep 2>&1 | grep -A2 "SCRIPT ERROR"
python3 -I - "$O" "$S" <<'P'
import sys, glob, re
from PIL import Image
f = [(tuple(map(int, re.findall(r'_(\d+)_(\d+)\.png', p)[0])), p) for p in glob.glob('shot_sw_*.png')]
o = Image.new('RGB', (max(a[0] for a, _ in f) + 1280, max(a[1] for a, _ in f) + 720)); s = float(sys.argv[2])
for (x, y), p in f: o.paste(Image.open(p).convert('RGB'), (x, y))
o.resize((int(o.width * s), int(o.height * s)), Image.LANCZOS).save(sys.argv[1]); print(sys.argv[1], o.size)
P
rm -f shot_sw_*.png
