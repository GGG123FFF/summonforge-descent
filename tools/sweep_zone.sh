#!/bin/bash
# A whole zone as one picture: GODOT=<engine> tools/sweep_zone.sh <room> <w> <h> <out.png> [scale]   (needs a renderer)
cd "$(dirname "$0")/../project"; rm -f shot_atlasz_*.png
timeout 150 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --path . world.tscn -- --shot=atlasz --zone=$1 --atlasbox=0,0,$2,$3 $EXTRA 2>&1 | grep -A2 "SCRIPT ERROR"
for f in shot_atlasz_*.png; do mv $f ${f/atlasz/atlasb}; done
python3 ../tools/stitch_box.py . "$4" 0 0 $2 $3 ${5:-1}; rm -f shot_atlasb_*.png
