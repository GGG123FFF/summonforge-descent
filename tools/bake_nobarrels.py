#!/usr/bin/env python3
"""Takes the crate off the little dock, the barrel from the fish market, and the four barrels off the boathouse's deck (they're painted into the pack's picture), and cuts out the purple the pack left in the gaps.
Safe to run twice.   python3 -I tools/bake_nobarrels.py <project/art>"""
import sys, json
from PIL import Image
D = sys.argv[1] + '/'; A = json.load(open(D + 'atlas.json')); e = A['a10_diver']; ox, oy, w, h = e['r']
sheet = Image.open(D + e['f']).convert('RGBA'); im = sheet.crop((ox, oy, ox + w, oy + h)); p = im.load()
for y in range(h):
    for x in range(w):
        r, g, b, a = p[x, y]
        if a and 128 <= r < 150 and 88 <= g < 110 and 128 <= b < 152: p[x, y] = (0, 0, 0, 0)
src = im.copy(); q = src.load()
def deck(x0, y0, x1, y1):      # planks, carried up from the clean stretch at the front
    for y in range(y0, y1):
        for x in range(x0, x1): p[x, y] = q[x, 128 + (y - 128) % 10]
deck(145, 90, 188, 128)
for y in range(82, 90):      # and what stood up above the deck
    for x in range(147, 178): p[x, y] = (0, 0, 0, 0)
for x in range(145, 188): p[x, 88] = q[20 + x % 8, 88]; p[x, 89] = q[20 + x % 8, 89]
for y in range(108, 124):      # the wall behind the front one
    for x in range(123, 143): p[x, y] = q[96 + (x - 123) % 14, y] if y > 120 else q[57 + (x - 123) % 17, 111 + (y - 108) % 8]
for y in range(124, 136):
    for x in range(122, 144): p[x, y] = q[96 + (x - 122), y]
sheet.paste(im, (ox, oy)); sheet.save(D + e['f'])

for nm in ('a12_dock', 'w:a12_dock'):      # and in the snow
    e = A[nm]; ox, oy, w, h = e['r']; sheet = Image.open(D + e['f']).convert('RGBA'); im = sheet.crop((ox, oy, ox + w, oy + h)); p = im.load(); q = im.copy().load()
    for y in range(25, 52):      # the same planks, from further along (the deck's edge runs 18 down for every 38 across)
        for x in range(68, 98):
            if y > 26 or x < 88: p[x, y] = q[x + 38, y + 18]
    sheet.paste(im, (ox, oy)); sheet.save(D + e['f'])

e = A['a10_market']; ox, oy, w, h = e['r']; sheet = Image.open(D + e['f']).convert('RGBA'); im = sheet.crop((ox, oy, ox + w, oy + h)); p = im.load(); q = im.copy().load()
for y in range(104, h):      # the barrel by the door: the sacks from the other end of the wall, turned round
    for x in range(0, 21): p[w - 1 - x, y] = q[x, y]
sheet.paste(im, (ox, oy)); sheet.save(D + e['f'])

