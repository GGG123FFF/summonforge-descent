#!/bin/bash
# Bakes art/map.png, the picture on the Map tab: sweeps the overworld in two halves (each screen draws the side of the
# town wall its centre is on), stitches them and shrinks them to the size the map is drawn at. Needs a renderer.
#   GODOT=<engine> tools/bake_map.sh        (from the repo root; run it after any change to the land)
set -e
cd "$(dirname "$0")/../project"
T=$(mktemp -d)
half() {
	timeout 200 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --path . world.tscn -- --shot=atlasb --atlasbox=$2 >/dev/null 2>&1
	python3 ../tools/stitch_box.py . "$T/$1.png" ${2//,/ } 0.25
	rm -f shot_atlasb_*.png
}
half a 0,0,5440,1870
half b 0,1870,5440,2910
python3 - "$T" art/map.png <<'P'
import sys
from PIL import Image, ImageFilter
a, b = Image.open(sys.argv[1] + '/a.png'), Image.open(sys.argv[1] + '/b.png')
m = Image.new('RGB', (1360, 1195)); m.paste(a, (0, 0)); m.paste(b, (0, 467))
m = m.resize((590, 518), Image.LANCZOS).filter(ImageFilter.UnsharpMask(0.8, 70, 2))
m.save(sys.argv[2]); print('map', m.size)
P
