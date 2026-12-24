#!/usr/bin/env python3
# v84 / Descent 1.4: gives the Godot game what the web game's champions, relics, road and moving legendaries need.
# Usage: modes_export.py <art out dir> <art_in dir> <web dir with index.html> <project dir>
import sys, json, os, glob, re, base64, io
from PIL import Image
ART, RAW, WEB, PRJ = sys.argv[1:5]; HERE = os.path.dirname(os.path.abspath(__file__)); D = PRJ+'/art/cards/'
M = json.load(open(HERE+'/modes.json')); C = json.load(open(D+'cards.json'))['cards']; POW = json.load(open(D+'cards.json'))['powers']
RV = Image.open(RAW+'/raven/Free - Raven Fantasy Icons/Full Spritesheet/32x32.png').convert('RGBA'); names = list(M['boons'])+['rn_'+k for k in M['road']['icons']]; o = Image.new('RGBA', (32*len(names), 32))
for i, k in enumerate(names): c, r = M['boons'][k]['ic'] if k in M['boons'] else M['road']['icons'][k[3:]]; o.paste(RV.crop((c*32, r*32, c*32+32, r*32+32)), (i*32, 0))
o.save(D+'relics.png'); M['icons'] = names
for b in M['bosses']:
    if 'fd' in b: b['f'] = b.pop('fd'); b['sp'] = b.pop('spd'); b['pw'] = b.pop('pwd')
    gone = [i for i in b['sp'] if i not in C]; b['sp'] = [i for i in b['sp'] if i in C]; assert len(b['sp']) >= 11 and all(C[i]['f'] == b['f'] and 'r' in C[i] for i in b['sp']) and b['pw'] in POW, (b['id'], len(b['sp'])); print(b['n'], 'without', gone)
css = ''.join(open(f).read() for f in glob.glob(WEB+'/art*.css'))
def pic(k):
    if os.path.exists(f'{ART}/scenes/{k}.png'): return Image.open(f'{ART}/scenes/{k}.png').convert('RGB')
    m = re.search(r'\.a-'+re.escape(k)+r'(?=[,{])[^{}]*\{background-image:url\(["\']?data:image/\w+;base64,([^)"\']+)', css); return Image.open(io.BytesIO(base64.b64decode(m[1]))).convert('RGB')
for e in M['events']:
    for q in e['o']:   # cards don't pay gold in the valley: a rest instead
        if q['fx'][0][0] == 'gold': q['fx'] = [['life', 4]]; q['d'] = 'Heal 4.'; q['n'] = {'Search the rim': 'Drink from the bucket', 'Keep your deck': 'Sit and watch him shuffle'}[q['n']]
    e['a'] = 'ev_'+e['id'] if not pic(e['a']).save(D+'ev_'+e['id']+'.png') else ''
pic('bs_harvest').save(D+'bs_harvest.png'); pic('tb_callwild').save(D+'ev_camp.png'); pic('tr_clear').save(D+'ev_road.png')
os.makedirs(D+'live', exist_ok=True); n = 0
for f in sorted(glob.glob(ART+'/live/*.png')):
    k = os.path.basename(f)[:-4]
    if k in C: Image.open(f).convert('RGB').save(D+f'live/{k}.webp', 'WEBP', quality=84, method=6); n += 1
M['live'] = sorted(os.path.basename(f)[:-5] for f in glob.glob(D+'live/*.webp'))
json.dump(M, open(D+'modes.json', 'w'), ensure_ascii=False, separators=(',', ':')); print(n, 'loops', sum(os.path.getsize(f) for f in glob.glob(D+'live/*'))//1024, 'KB')
print('now run: python3 -I tools/bake_road.py project/art   (camp, caravan, well, mirror and sharp have pictures of their own since v3.6.1)')
