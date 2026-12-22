#!/usr/bin/env python3
# Paints the spell, terrain and trap pictures as pixel scenes: a layered backdrop, creatures from the card sheets, and spell effects.
# Usage: scenes.py <art packs dir> <Ansimuz Legacy "Assets" dir> <card art dir> <out dir> [ids...]
import sys, os, math, random, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageOps
IN, LEG, CARDS, OUT = sys.argv[1:5]; ONLY = sys.argv[5:]
GE = LEG + '/Gothicvania/Environments/'; FXD = LEG + '/Explosions and Magic/'
W, H = 288, 320
os.makedirs(OUT, exist_ok=True)

def load(p): return Image.open(p).convert('RGBA')
def up(im, k): return im.resize((max(1, round(im.width*k)), max(1, round(im.height*k))), Image.NEAREST if k >= 1 else Image.LANCZOS)

class Scene:
    def __init__(s, seed=1, base=(12, 14, 22)):
        s.im = Image.new('RGBA', (W, H), base+(255,)); s.r = random.Random(seed); s.n = np.random.RandomState(seed)
    def put(s, im, x, y, a=1.0):
        if a < 1: im = im.copy(); im.putalpha(im.getchannel('A').point(lambda v: int(v*a)))
        s.im.alpha_composite(im, (max(0, x), max(0, y)), (max(0, -x), max(0, -y))) if x < W and y < H and x+im.width > 0 and y+im.height > 0 else None
        return s
    def layer(s, p, x=0, y=None, k=2, tile=True, a=1.0, bottom=None, tint=None):
        im = up(load(p), k)
        if tint: im = tinted(im, *tint)
        if y is None: y = (bottom if bottom is not None else H) - im.height
        if tile:
            x = x % im.width - im.width
            while x < W: s.put(im, x, y, a); x += im.width
        else: s.put(im, x, y, a)
        return s
    def grad(s, stops, y0=0, y1=H):
        a = np.zeros((H, W, 4), np.uint8); ys = np.linspace(0, 1, max(1, y1-y0)); ps = [p for p, _ in stops]
        for c in range(4): a[y0:y1, :, c] = np.interp(ys, ps, [(q+(255,))[:4][c] for _, q in stops])[:, None].astype(np.uint8)
        # four-step dither so the sky keeps a pixel look
        s.im.alpha_composite(Image.fromarray(a)); return s
    def glow(s, x, y, r, col, a=1.0, ry=None):
        yy, xx = np.mgrid[0:H:2, 0:W:2]; d = np.sqrt(((xx-x)/r)**2+((yy-y)/(ry or r))**2); v = np.clip(1-d, 0, 1)**1.7*a
        v = np.round(v*14)/14
        g = np.zeros((H//2, W//2, 3), np.float32); g[:] = col; g *= v[..., None]
        add = np.asarray(Image.fromarray(g.clip(0, 255).astype(np.uint8)).resize((W, H), Image.NEAREST), np.int32)
        b = np.asarray(s.im, np.int32).copy(); b[..., :3] = 255-(255-b[..., :3])*(255-add)//255
        s.im = Image.fromarray(b.astype(np.uint8)); return s
    def shade(s, col, a): s.im.alpha_composite(Image.new('RGBA', (W, H), col+(int(255*a),))); return s
    def grade(s, sat=1, con=1, bri=1):
        im = s.im.convert('RGB'); im = ImageEnhance.Color(im).enhance(sat); im = ImageEnhance.Contrast(im).enhance(con); s.im = ImageEnhance.Brightness(im).enhance(bri).convert('RGBA'); return s
    def rays(s, x, y, col, n=9, a=.35, length=420, a0=0, a1=2*math.pi, w=.07):
        lay = Image.new('RGBA', (W//2, H//2)); d = ImageDraw.Draw(lay)
        for i in range(n):
            t = a0+(a1-a0)*(i+.5)/n+s.r.uniform(-.05, .05); q = w*s.r.uniform(.5, 1.3)
            d.polygon([(x/2, y/2)]+[(x/2+math.cos(t+e)*length/2, y/2+math.sin(t+e)*length/2) for e in (-q, q)], fill=col+(int(255*a*s.r.uniform(.5, 1)),))
        s.im.alpha_composite(up(lay, 2)); return s
    def motes(s, n, cols, y0=0, y1=H, size=(2, 4), a=(.4, 1), x0=0, x1=W):
        lay = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(lay)
        for _ in range(n):
            q = s.r.choice(range(size[0], size[1]+1, 2)); x = s.r.randrange(x0//2, x1//2)*2; y = s.r.randrange(y0//2, y1//2)*2
            d.rectangle([x, y, x+q-1, y+q-1], fill=s.r.choice(cols)+(int(255*s.r.uniform(*a)),))
        s.im.alpha_composite(lay); return s
    def mist(s, y, h, col, a=.6, k=5):
        g = s.n.rand(5, 9); f = np.asarray(Image.fromarray((g*255).astype(np.uint8)).resize((W//4, H//4), Image.BICUBIC), np.float32)/255
        yy = np.arange(H//4)*4; e = np.clip(1-np.abs(yy-y)/h, 0, 1)[:, None]; v = np.round(np.clip(f*e*1.5, 0, 1)*k)/k*a
        m = np.zeros((H//4, W//4, 4), np.uint8); m[..., :3] = col; m[..., 3] = (v*255).astype(np.uint8); s.im.alpha_composite(up(Image.fromarray(m), 4)); return s
    def unit(s, cid, x, foot, h, row=0, col=0, flip=False, tint=None, a=1.0, sil=None, rim=None, shadow=True, rot=0):
        im = cell(cid, row, col); k = h/im.height; im = up(im, k) if k < 1 or abs(k-round(k)) < .05 else im.resize((round(im.width*k), h), Image.NEAREST if k > 1.6 else Image.LANCZOS)
        if flip: im = ImageOps.mirror(im)
        if tint: im = tinted(im, *tint)
        if sil: im = solid(im, sil)
        if rot: im = im.rotate(rot, Image.NEAREST, True)
        x -= im.width//2; y = foot-im.height
        if shadow and not rot: d = Image.new('RGBA', (W, H)); ImageDraw.Draw(d).ellipse([x+im.width*.14, foot-7, x+im.width*.86, foot+5], fill=(0, 0, 0, 110)); s.im.alpha_composite(d)
        if rim:
            r = solid(im, rim)
            for dx, dy in ((-2, 0), (2, 0), (0, -2), (0, 2)): s.put(r, x+dx, y+dy, a)
        return s.put(im, x, y, a)
    def fx(s, im, x, y, k=1, rot=0, flip=False, hue=None, a=1.0, add=False):
        im = up(im, k)
        if flip: im = ImageOps.mirror(im)
        if rot: im = im.rotate(rot, Image.NEAREST, True)
        if hue is not None: im = hueto(im, hue)
        x -= im.width//2; y -= im.height//2
        if add:
            q = Image.new('RGBA', (W, H)); t = s.im; s.im = q; s.put(im, x, y, a); q = s.im; s.im = t
            m = np.asarray(q, np.int32); b = np.asarray(s.im, np.int32).copy(); b[..., :3] = np.minimum(255, b[..., :3]+m[..., :3]*m[..., 3:]//255); s.im = Image.fromarray(b.astype(np.uint8)); return s
        return s.put(im, x, y, a)
    def bolt(s, x0, y0, x1, y1, col=(150, 210, 255), w=4, jag=26, forks=3):
        def path(a, b, j):
            if j < 4: return [a, b]
            m = ((a[0]+b[0])/2+s.r.uniform(-j, j), (a[1]+b[1])/2+s.r.uniform(-j, j)*.4); return path(a, m, j/2)[:-1]+path(m, b, j/2)
        lay = Image.new('RGBA', (W//2, H//2)); d = ImageDraw.Draw(lay)
        def ln(p, w): p = [(q[0]/2, q[1]/2) for q in p]; d.line(p, fill=col+(255,), width=max(1, w)); d.line(p, fill=(255, 255, 255, 255), width=max(1, w-2))
        p = path((x0, y0), (x1, y1), jag)
        for _ in range(forks):
            i = s.r.randrange(len(p)//4, len(p)*3//4); q = p[i]; t = s.r.choice((-1, 1)); ln(path(q, (q[0]+t*s.r.uniform(30, 80), q[1]+s.r.uniform(30, 80)), jag/2), 1)
        ln(p, w)
        gl = lay.filter(ImageFilter.GaussianBlur(5)); g = np.asarray(up(gl, 2), np.int32); b = np.asarray(s.im, np.int32).copy(); b[..., :3] = np.minimum(255, b[..., :3]+g[..., :3]*g[..., 3:]//150); s.im = Image.fromarray(b.astype(np.uint8))
        s.im.alpha_composite(up(lay, 2)); return s
    def circle(s, x, y, r, col, ry=None, a=.9, marks=12, w=2):
        lay = Image.new('RGBA', (W//2, H//2)); d = ImageDraw.Draw(lay); X, Y = x/2, y/2; R = r/2; Q = (ry or r)/2; c = col+(int(255*a),)
        for f in (1, .84, .5): d.ellipse([X-R*f, Y-Q*f, X+R*f, Y+Q*f], outline=c, width=w if f == 1 else 1)
        P = lambda t, f: (X+math.cos(t)*R*f, Y+math.sin(t)*Q*f)
        for i in range(marks): t = 2*math.pi*i/marks; d.line([P(t, .88), P(t, .97)], fill=c, width=1)
        for o in (0, math.pi/3): t = [P(o+2*math.pi*i/3-math.pi/2, .84) for i in range(3)]; d.polygon(t, outline=c)
        g = lay.filter(ImageFilter.GaussianBlur(3)); s.im.alpha_composite(up(g, 2)); s.im.alpha_composite(up(lay, 2)); return s
    def vig(s, a=.55):
        yy, xx = np.mgrid[0:H, 0:W]; d = np.sqrt(((xx-W/2)/(W*.72))**2+((yy-H/2)/(H*.72))**2); v = 1-np.clip(d-.45, 0, 1)*a*1.5
        b = np.asarray(s.im, np.float32).copy(); b[..., :3] *= np.clip(v, 0, 1)[..., None]; s.im = Image.fromarray(b.astype(np.uint8)); return s

def tinted(im, col, a):
    b = np.asarray(im, np.float32).copy(); b[..., :3] = b[..., :3]*(1-a)+np.array(col)*a*(.35+.65*b[..., :3].mean(-1, keepdims=True)/160); return Image.fromarray(b.clip(0, 255).astype(np.uint8))
def solid(im, col): r = Image.new('RGBA', im.size, col+(0,)); r.putalpha(im.getchannel('A').point(lambda v: 255 if v > 100 else 0)); return r
def hueto(im, col):
    a = np.asarray(im, np.float32); l = a[..., :3].max(-1)/255; w = np.clip(a[..., :3].min(-1)/255, 0, 1)[..., None]
    o = a.copy(); o[..., :3] = np.array(col)*l[..., None]*(1-w)+255*w; return Image.fromarray(o.clip(0, 255).astype(np.uint8))
import json
META = {k: v['art'] for k, v in json.load(open(CARDS+'/cards.json'))['cards'].items()}
VAL = '/home/claude/art_out/vunits/'
def cell(cid, row=0, col=0):
    v = os.path.exists(f'{VAL}{cid}.png'); im = load(f'{VAL}{cid}.png' if v else f'{CARDS}/{cid}.png'); a = {'sheet': 1} if v else META[cid]; w, h = (im.width//5, im.height//4) if a.get('sheet') else (im.width//max(1, a.get('n', 1)), im.height)
    if not a.get('sheet'): row = 0; col = min(col, max(1, a.get('n', 1))-1)
    c = im.crop((col*w, row*h, (col+1)*w, (row+1)*h)); return c.crop(c.getchannel('A').point(lambda v: 255 if v > 40 else 0).getbbox())
def pfx(name, i, n=None):
    im = load(glob.glob(f'{IN}/pfx/*{name}_spritesheet.png')[0]); c = im.width//100; return im.crop((i % c*100, i//c*100, i % c*100+100, i//c*100+100))
def rav(col, row): im = load(f'{IN}/raven/Free - Raven Fantasy Icons/Full Spritesheet/32x32.png'); return im.crop((col*32, row*32, col*32+32, row*32+32))
def slash(name, i): im = load(f'{IN}/slash/{name}/PNG/'+sorted(os.listdir(f'{IN}/slash/{name}/PNG'))[i-1]); return im.crop(im.getbbox()).resize((lambda b: (round((b[2]-b[0])*200/max(b[2]-b[0], b[3]-b[1])), round((b[3]-b[1])*200/max(b[2]-b[0], b[3]-b[1]))))(im.getbbox()), Image.LANCZOS)
def panel(p, box, hue=None, zoom=1.0, dx=0):
    im = load(IN+p).crop(box); t = W/H
    w, h = im.size; nw, nh = (w, w/t) if w/t <= h else (h*t, h); nw, nh = nw/zoom, nh/zoom; im = im.crop((round((w-nw)/2+dx), round((h-nh)/2), round((w+nw)/2+dx), round((h+nh)/2))).resize((W, H), Image.LANCZOS)
    s = Scene(); s.im = hueto(im, hue) if hue else im; return s
def art(p, box=None):
    im = load(IN+p); w, h = im.size; nw = min(w, h*W/H); im = im.crop((round((w-nw)/2), 0, round((w+nw)/2), h) if not box else box).resize((W, H), Image.LANCZOS); s = Scene(); s.im = im; return s

# ---------- backdrops ----------
def dusk_red(x=0): s = Scene(3); d = GE+'Mountain Dusk/version B/Layers/'; [s.layer(d+f+'.png', x*q, k=1.5, bottom=H) for f, q in (('sky', 0), ('far-mountains', 1), ('middle-mountains', 1), ('far-trees', 1), ('myst', 1), ('near-trees', 1))]; return s
def dusk_blue(x=0): s = Scene(4); d = GE+'Mountain Dusk/version A/Layers/'; [s.layer(d+f+'.png', x, k=1.5, bottom=H) for f in ('sky', 'far-clouds', 'far-mountains', 'near-clouds', 'mountains', 'trees')]; return s
def canyon(x=0): s = Scene(5); d = GE+'Mountain Dusk/Version C/layers/'; [s.layer(d+f+'.png', x, k=1.5, bottom=H) for f in ('sky', 'clouds', 'far-mountains', 'canyon', 'front')]; return s
def town(x=0, front=True):
    s = Scene(6); d = GE+'night-town-background-files/layers/night-town-background-'
    for f, b in (('sky', H), ('clouds', H), ('mountains', H), ('far-buildings', 250), ('forest', 270)) + ((('town', H),) if front else ()): s.layer(d+f+'.png', x, k=1.6, bottom=b)
    return s
def mistwood(x=0): s = Scene(7); d = GE+'mist-forest-background/layers/mist-forest-background-'; s.layer(d+'back.png', x, k=1.5); s.layer(d+'back-trees.png', x, k=1.5); s.layer(d+'rocks.png', x, k=1.5); s.layer(d+'tree.png', x-150, k=1.5, tile=False); return s
def road(x=0): s = Scene(8); d = GE+'forest-road-background/PNG/'; [s.layer(d+f+'.png', x, k=1.45, bottom=H) for f in ('back', 'middle', 'front')]; return s
def crop(p, box): s = Scene(9); im = load(p).crop(box); k = max(W/im.width, H/im.height); im = up(im, k); s.put(im, (W-im.width)//2, H-im.height); return s
def haunted(x=0): return crop(GE+'HauntedForest/preview.png' if os.path.exists(GE+'HauntedForest/preview.png') else HA, (60+x, 0, 276+x, 240))
HA = next(iter([p for p in glob.glob(GE+'HauntedForest/**/*review*.png', recursive=True)]), '')
def lava(x=0): return crop(GE+'lava-background/Preview.png', (80+x, 0, 296+x, 240))
def country(x=0): return crop(GE+'country-platform-files/country-platform-preview.png', (170+x, 22, 352+x, 224))
def glacial(x=0): return crop(glob.glob(IN+'/glac/*/background_glacial_mountains.png')[0], (90+x, 0, 284+x, 216))
def grassy(x=0): return crop(glob.glob(IN+'/grassy/*/*preview_fullcolor.png')[0], (98+x, 0, 292+x, 216))
def castle(x=0): return crop(GE+'Old-dark-Castle-tileset-Files/PNG/preview-old-dark-castle-interior-tileset.png', (640+x, 30, 886+x, 304))
def graveyard(): s = town(40, False); s.shade((10, 30, 34), .25); s.ground((10, 16, 20), 262); return s
def ground(s, col, y, amp=6):
    d = ImageDraw.Draw(s.im); r = s.r; h = y
    for x in range(0, W, 4): h = max(y-amp, min(y+amp, h+r.choice((-2, 0, 0, 2)))); d.rectangle([x, h, x+3, H], fill=col+(255,)); d.rectangle([x, h, x+3, h+1], fill=tuple(min(255, c+26) for c in col)+(255,))
    return s
Scene.ground = ground
def grave(s, x, y, k=1.0, cross=False, col=(74, 82, 96)):
    d = ImageDraw.Draw(s.im); w, h = int(30*k)//2*2, int(40*k)//2*2; dk = tuple(c*6//10 for c in col); lt = tuple(min(255, c+34) for c in col)
    if cross:
        d.rectangle([x-4, y-h, x+3, y], fill=col); d.rectangle([x-w//2, y-h+10, x+w//2-1, y-h+17], fill=col); d.rectangle([x-4, y-h, x-3, y], fill=lt); d.rectangle([x+2, y-h, x+3, y], fill=dk)
    else:
        d.rectangle([x-w//2, y-h+8, x+w//2-1, y], fill=col); d.rectangle([x-w//2+4, y-h, x+w//2-5, y-h+8], fill=col); d.rectangle([x-w//2+2, y-h+4, x+w//2-3, y-h+8], fill=col)
        d.rectangle([x-w//2, y-h+8, x-w//2+1, y], fill=lt); d.rectangle([x+w//2-4, y-h+8, x+w//2-1, y], fill=dk)
        for i in range(3): d.rectangle([x-w//4, y-h+14+i*6, x+w//4-(i*4), y-h+15+i*6], fill=dk)
    return s
Scene.grave = grave
def acorn(k=2, rot=0):
    m = ["....bb....", "...bccb...", ".bbccccbb.", "bccdccdccb", "bdccdccddb", ".bbbbbbbb.", ".booyyoob.", ".booyoooob", ".bnooooob.", "..bnnoob..", "...bnnb...", "....bb...."]
    pal = {'b': (52, 28, 18), 'c': (150, 100, 58), 'd': (112, 70, 40), 'o': (206, 132, 52), 'y': (246, 200, 104), 'n': (160, 90, 34)}; im = Image.new('RGBA', (10, 12))
    for y, l in enumerate(m):
        for x, c in enumerate(l):
            if c in pal: im.putpixel((x, y), pal[c]+(255,))
    return up(im, k).rotate(rot, Image.NEAREST, True)
def bell(s, x, y, R):
    lay = Image.new('RGBA', (W//2, H//2)); d = ImageDraw.Draw(lay); X, Y, r = x//2, y//2, R//2; n = int(r*1.5)
    prof = [(0, .16), (.06, .34), (.16, .47), (.4, .55), (.62, .64), (.8, .8), (.92, 1), (1, 1.02)]
    ramp = [(58, 28, 14), (112, 62, 22), (168, 104, 34), (222, 156, 54), (250, 204, 96), (255, 240, 176)]
    d.ellipse([X-r*.14, Y+n-3, X+r*.14, Y+n+r*.24], fill=(58, 28, 14, 255)); d.ellipse([X-r*.18, Y-r*.3, X+r*.18, Y+r*.06], outline=(168, 104, 34, 255), width=3)
    for i in range(n):
        t = i/n; hw = np.interp(t, [p[0] for p in prof], [p[1] for p in prof])*r
        for j in range(int(-hw), int(hw)+1):
            u = j/max(1, hw); v = math.exp(-((u+.42)/.3)**2)*1.0+.42*math.cos(u*1.45)+(.12 if t > .86 else 0)
            q = min(5, max(0, int(v*4.4+((i+j) % 2)*.45)))
            if any(abs(t-b) < .017 for b in (.2, .7, .86)): q = max(0, q-2)
            if abs(u) > 1-1.6/max(1, hw): q = 0
            lay.putpixel((min(W//2-1, max(0, X+j)), min(H//2-1, Y+i)), ramp[q]+(255,))
    s.im.alpha_composite(up(lay, 2)); return s
Scene.bell = bell

FIRE = [(255, 214, 120), (255, 150, 60), (240, 90, 40)]; SNOW = [(255, 255, 255), (200, 230, 255)]; GREEN = [(190, 255, 140), (110, 220, 110)]; GOLD = [(255, 236, 160), (255, 206, 96)]; VIO = [(214, 160, 255), (160, 100, 240)]
SK = '/axe/Art/Battle_Axemaiden_skills.png'; HU = '/hunt/Art/Dark_Fantasy/Cyberpunk_Sword_Huntress_dual_skills.png'; M1 = '/mag/Art/Dark_Fantasy/Lightning_Academy_Magister_dual_skills_01.png'; GA = '/freepack/Generated Art/'
S = {}
def scene(f): S[f.__name__] = f; return f
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'scene_list.py')).read())
if __name__ == '__main__':
    for k, f in S.items():
        if ONLY and k not in ONLY: continue
        s = f(); s.im.convert('RGB').save(f'{OUT}/{k}.png'); print(k, end=' ', flush=True)
