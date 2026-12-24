#!/usr/bin/env python3
"""The whole world on one sheet: every outdoor place as it looks in the game, laid out where it joins on, doors numbered.
First sweep each place at half size into <dir> (tools/sweep_zone.sh <room> <w> <h> <dir>/<room>.png 0.5) and the overworld into
<dir>/valley.png.   python3 -I tools/world_map.py <dir> <out.png> <font.ttf> <bold.ttf>"""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D, OUT, F1, F2 = sys.argv[1:5]; OY = 400; W, H = 7560, 5140
P = {'valley': (1700, 1500, 'The Valley'), 'pass': (2020, 480, 'The Mountain Pass'), 'hart': (610, 460, 'The Hartwood'), 'thorn': (812, 1783, 'Thornwood'), 'glade': (60, 1640, 'Greenwood Glade'), 'orchard': (60, 2130, 'The Old Orchard'),
     'pasture': (60, 2620, 'Thistledown Pasture'), 'fen': (440, 3064, 'The Hollow Fen'), 'hollow': (400, 3936, 'Sunken Hollow'), 'temple': (4550, 1130, 'The Lost Temple'), 'cinder': (1960, 4040, 'The Cinder Stair'), 'quarry': (2950, 620, 'The Old Quarry'), 'ridge': (2950, -90, 'Highland Ridge'),
     'waste': (4550, 2200, 'The Amber Waste'), 'cove': (4550, 3220, 'Tidal Cove'), 'harbour': (3000, 4020, 'Harbour Lantern'), 'isle': (3780, 4020, 'Lantern Isle'), 'skerry': (4550, 4020, 'The Skerry')}
# a: (place, x, y in the game's own pixels), b: the same, what it is, road (True) or a shortcut you earn
DOORS = [(('valley', 1280, 330), ('pass', 640, 1704), 'Farm to the Mountain Pass', 1), (('pass', 44, 1490), ('hart', 2526, 1300), "Drovers' road, east end", 1), (('hart', 640, 1890), ('thorn', 890, 100), "Drovers' road, south end (copper axe for the brambles)", 1),
         (('valley', 112, 1476), ('thorn', 1452, 910), "Farm's south-west arch to Thornwood", 1), (('valley', 104, 2146), ('thorn', 760, 1600), 'North Lane to Thornwood (clear the fallen tree)', 1), (('thorn', 86, 706), ('glade', 640, 660), 'Deer path to the Glade', 1),
         (('thorn', 1452, 520), ('orchard', 640, 660), 'Hedge gap to the Orchard', 1), (('valley', 1480, 748), ('pasture', 640, 660), 'Farm lane to Thistledown Pasture', 2), (('pass', 1560, 1066), ('quarry', 56, 800), "Brann's bridge to the Old Quarry", 1),
         (('pass', 1560, 400), ('ridge', 34, 978), 'Goat track to Highland Ridge', 1), (('cinder', 324, 166), ('fen', 2262, 830), 'Cinder Stair to the Hollow Fen', 1), (('fen', 1560, 366), ('hollow', 92, 1130), 'Fen arch to Sunken Hollow', 1),
         (('valley', 4968, 2640), ('waste', 40, 960), 'Salt Road to the Amber Waste', 1), (('valley', 5330, 4396), ('cove', 40, 372), 'Quay steps to Tidal Cove', 1), (('valley', 3952, 4406), ('harbour', 640, 620), 'Lantern Quay to the pier', 1),
         (('harbour', 640, 330), ('isle', 640, 620), 'Ferry to Lantern Isle', 1), (('valley', 4760, 4440), ('skerry', 640, 600), "Tolly's boat to the Skerry", 1), (('valley', 4424, 800), ('temple', 68, 860), 'Temple road, from the farm', 1), (('valley', 1280, 4372), ('cinder', 704, 72), 'Cinder Gate, from Lower Town', 1), (('valley', 2900, 3590), ('valley', 3496, 3928), 'Garden Lane, Low Street and the new bridge', 2), (('ridge', 2920, 440), ('valley', 4886, 2150), 'Goods line, ridge to Brookside', 0),
         (('quarry', 2400, 1344), ('valley', 1610, 2014), 'Block tram, quarry to the forge', 0), (('waste', 2620, 1440), ('cinder', 984, 406), "Glass Stair to Delvers' Landing", 0), (('hollow', 1056, 436), ('temple', 1494, 1060), 'Drowned stair to the Lost Temple', 0), (('cove', 1060, 512), ('valley', 3657, 3002), 'Rowing boat to the old boathouse', 0)]
MARKS = [('valley', 370, 640, 'Your farm'), ('valley', 3668, 1170, 'The field barn'), ('valley', 4180, 660, 'The old oak'), ('temple', 1494, 920, 'The altar'), ('temple', 1494, 250, 'Hall of Totems'), ('temple', 1494, 1590, 'The still pool'), ('temple', 300, 1440, "The masons' yard"), ('valley', 1180, 2560, 'Lanternrest'), ('valley', 4240, 2860, 'Brookside'), ('valley', 4691, 2400, 'Observatory'), ('valley', 1640, 3950, 'The Last Lamp'), ('valley', 960, 3920, 'Bell House'), ('valley', 700, 4350, 'Lower Town'), ('cinder', 704, 660, 'Descent Gate'), ('cinder', 440, 262, "Delvers' Landing"), ('valley', 4350, 4260, 'Lantern Quay'), ('valley', 2130, 2780, 'Pond Green'),
         ('pass', 800, 330, 'The Old Mine'), ('pass', 250, 1090, "Adventurers' Guild"), ('hart', 1280, 560, 'The ruined temple'), ('hart', 460, 860, 'The mere'), ('hart', 2030, 720, 'The long lawn'), ('hart', 1800, 1660, 'The warren'), ('thorn', 760, 800, 'The hollow oak'), ('thorn', 760, 260, 'The grove'),
         ('fen', 370, 470, 'The lamp house'), ('valley', 4936, 1330, 'The Long Acre'), ('ridge', 1960, 420, 'High Beacon'), ('ridge', 350, 490, 'The bothy'), ('waste', 900, 590, 'The Great Dome'), ('waste', 900, 890, 'Saltmarket'), ('waste', 2330, 290, 'Hall of Noon'), ('waste', 1560, 1100, 'The oasis'), ('cove', 1484, 215, 'Sea cave'), ('cove', 690, 700, 'The wreck'), ('hollow', 1056, 540, 'The Drowned Choir'), ('quarry', 1420, 1360, 'The crane')]
f = lambda s, b=0: ImageFont.truetype(F2 if b else F1, s); BG, BRASS, INK, PANEL, HI = (13, 27, 29), (216, 176, 90), (240, 231, 211), (24, 46, 47), (255, 171, 77)
im = Image.new('RGB', (W, H), BG); d = ImageDraw.Draw(im); size = {}
for y in range(0, H, 64):
    for x in range((y // 64 % 2) * 32, W, 64): d.rectangle((x, y, x + 3, y + 3), fill=(19, 37, 39))
src = {k: Image.open('%s/%s.png' % (D, k)).convert('RGB') for k in P}
at = lambda q: (P[q[0]][0] + q[1] / 2, P[q[0]][1] + OY + q[2] / 2)
def bez(a, b, k=.0):
    (x0, y0), (x1, y1) = a, b; mx, my = (x0 + x1) / 2, (y0 + y1) / 2; cx, cy = mx - (y1 - y0) * k, my + (x1 - x0) * k; return [((1 - t) ** 2 * x0 + 2 * (1 - t) * t * cx + t * t * x1, (1 - t) ** 2 * y0 + 2 * (1 - t) * t * cy + t * t * y1) for t in [i / 40 for i in range(41)]]
for a, b, n, road in DOORS:            # roads, behind the pictures
    if road == 1: q = bez(at(a), at(b), .08); d.line(q, fill=(60, 46, 24), width=30, joint='curve'); d.line(q, fill=BRASS, width=16, joint='curve')
def plate(cx, y, t, fn, fill=PANEL, ink=INK, edge=BRASS, pad=(18, 8), w=4):
    b = d.textbbox((0, 0), t, font=fn); tw, th = b[2] - b[0], b[3] - b[1]; r = (cx - tw / 2 - pad[0], y, cx + tw / 2 + pad[0], y + th + pad[1] * 2); d.rectangle(r, fill=fill, outline=edge, width=w); d.text((cx - tw / 2 - b[0], y + pad[1] - b[1]), t, font=fn, fill=ink)
for k, (x, y, n) in P.items():
    y += OY; i = src[k]; d.rectangle((x - 14, y - 14, x + i.width + 13, y + i.height + 13), fill=(8, 16, 17)); d.rectangle((x - 9, y - 9, x + i.width + 8, y + i.height + 8), fill=BRASS); im.paste(i, (x, y))
for k, x, y, n in MARKS:
    cx, cy = at((k, x, y)); plate(cx, cy, n, f(28), fill=(18, 30, 32), edge=(98, 84, 52), pad=(10, 6), w=2)
for k, (x, y, n) in P.items(): plate(x + src[k].width / 2, y + OY - 52, n, f(50 if k != 'valley' else 64, 1), pad=(26, 12), w=5)
def badge(c, n, road, r=31): x, y = c; d.ellipse((x - r - 4, y - r - 4, x + r + 4, y + r + 4), fill=(20, 14, 8)); d.ellipse((x - r, y - r, x + r, y + r), fill=HI if road else (127, 216, 192)); d.text((x, y), str(n), font=f(36, 1), fill=(26, 16, 6), anchor='mm')
for i, (a, b, n, road) in enumerate(DOORS): badge(at(a), i + 1, road); badge(at(b), i + 1, road)
d.text((70, 90), 'SUMMONFORGE DESCENT', font=f(120, 1), fill=BRASS); d.text((74, 240), 'The world above ground', font=f(80), fill=INK); d.text((76, 350), 'Every outdoor area, in summer, with every road open. v3.6.1', font=f(44), fill=(155, 178, 171))
X, Y = 6110, 330; LH = 84; d.rectangle((X - 50, Y - 60, W - 50, 2620), fill=PANEL, outline=BRASS, width=6); d.text((X, Y - 30), 'Ways between', font=f(64, 1), fill=BRASS); y = Y + 100
for hd, r in (('Roads and boats', 1), ('Shortcuts you open yourself', 0)):
    d.text((X, y), hd, font=f(48, 1), fill=INK); y += 84
    for i, q in enumerate(DOORS):
        if min(q[3], 1) == r: badge((X + 34, y + 18), i + 1, r, 27); d.text((X + 86, y + 18), q[2], font=f(44), fill=INK, anchor='lm'); y += LH - 6
    y += 14
im.save(OUT); im.resize((3780, 2570), Image.LANCZOS).save(OUT.rsplit('.', 1)[0] + '-small.jpg', quality=90); print(im.size)
