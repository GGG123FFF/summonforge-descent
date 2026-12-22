#!/usr/bin/env python3
# v83: full-art fixes. The four white-background paintings get a painted sky behind them, Magmaheart gets its own lava look, the Mimic Chest gets a proper scene.
# Usage: paint_v83.py <xianxia dir> <golem png> <out dir>
import sys, os, glob
import numpy as np, cv2
XD, GOL, OUT = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True)
def bg(w, h, top, mid, low, seed, sun=None):
    y = np.linspace(0, 1, h)[:, None]; a = np.zeros((h, w, 3), np.float32)
    for c in range(3): a[..., c] = np.interp(y, (0, .55, 1), (top[2-c], mid[2-c], low[2-c]))
    r = np.random.RandomState(seed); f = sum(cv2.resize(r.rand(int(3*2**i), int(3*2**i)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)/2**i for i in range(5)); f = (f-f.min())/(f.max()-f.min())
    a = a*(.72+.56*f[..., None])
    if sun: yy, xx = np.mgrid[0:h, 0:w]; d = np.sqrt((xx-w*sun[0])**2+(yy-h*sun[1])**2)/w; a += np.clip(1-d/sun[2], 0, 1)[..., None]**2*np.array(sun[3][::-1], np.float32)
    # far ridges
    for j, (b, s) in enumerate(((.62, .75), (.74, .5), (.88, .3))):
        n = np.interp(np.arange(w), np.linspace(0, w, 24), r.rand(24)); n = cv2.GaussianBlur(n.astype(np.float32)[None], (0, 0), w/70)[0]; yy = (b-.13*n)*h; m = (np.arange(h)[:, None] > yy[None]).astype(np.float32); m = cv2.GaussianBlur(m, (0, 0), 1.2)[..., None]; a = a*(1-m)+a*m*s
    return a.clip(0, 255)
def cut(src, out, *b):
    im = cv2.imread(src, cv2.IMREAD_UNCHANGED); al = im[..., 3]; ys, xs = np.where(al > 60); y0, y1, x0, x1 = ys.min(), ys.max(), xs.min(), xs.max()
    y0 = max(0, y0-24); ch = int((y1-y0)*.8); cw = int(ch*.74); cx = int((xs[ys < y0+ch*.55].min()+xs[ys < y0+ch*.55].max())/2); a = cv2.copyMakeBorder(im, 0, 0, 600, 600, cv2.BORDER_CONSTANT)[y0:y0+ch, cx+600-cw//2:cx+600+cw//2]
    h, w = a.shape[:2]; g = bg(w, h, *b); al = a[..., 3:].astype(np.float32)/255; gl = cv2.GaussianBlur(al[..., 0], (0, 0), w/22)[..., None]; g = g*(1-gl*.25)+np.array(b[4][3][::-1])*gl*1.1
    r = a[..., :3]*al+g*(1-al); cv2.imwrite(out, cv2.resize(r.clip(0, 255).astype(np.uint8), (236, 320), interpolation=cv2.INTER_AREA))
def lava(src, out):
    im = cv2.imread(src, cv2.IMREAD_COLOR); h, w = im.shape[:2]; f = im.astype(np.float32); v = cv2.cvtColor(im, cv2.COLOR_BGR2HSV).astype(np.float32)
    back = np.zeros((h+2, w+2), np.uint8); t = (7, 7, 7)                      # smooth studio background, found from the edges
    for x, y in [(x, y) for x in range(0, w, 5) for y in (0, h-1)]+[(x, y) for y in range(0, h, 5) for x in (0, w-1)]:
        if not back[y+1, x+1]: cv2.floodFill(im, back, (x, y), 0, t, t, 8 | (255 << 8) | cv2.FLOODFILL_MASK_ONLY)
    b = cv2.GaussianBlur(cv2.morphologyEx(back[1:-1, 1:-1], cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)), (0, 0), 1.2).astype(np.float32)[..., None]/255
    gr = cv2.GaussianBlur(((v[..., 0] > 24) & (v[..., 0] < 85) & (v[..., 1] > 90)).astype(np.float32), (0, 0), .8)[..., None]; l = v[..., 2:]/255
    ember = np.concatenate([20+60*l**2, 40+215*l**1.2, 90+230*l], 2); body = f*np.array([.95, .82, .78]); r = body*(1-gr)+ember.clip(0, 255)*gr
    yy, xx = np.mgrid[0:h, 0:w]; d = np.clip(1-np.sqrt(((xx-w/2)/(w*.62))**2+((yy-h*.62)/(h*.62))**2), 0, 1)[..., None]; g = np.array([26, 14, 40])+d**1.3*np.array([20, 74, 190]); r = r*(1-b)+g*b
    cv2.imwrite(out, r.clip(0, 255).astype(np.uint8))
f = sorted(glob.glob(XD+'/**/*.png', recursive=True)+glob.glob(XD+'/**/*.jpg', recursive=True)+glob.glob(XD+'/**/*.webp', recursive=True)); 
SRC = {}
for k, key in (('dawn_oracle', 'arcane_006'), ('xx_flamelotus', 'body_005'), ('xx_herbalist', 'medicine_003'), ('xx_jadesword', 'sword_001'), ('xx_harmony', 'harmony_009')):
    c = [x for x in f if key in x.lower() and 'fullbody_1024' in x]; SRC[k] = c[0] if c else None
BG = {'dawn_oracle': ((30, 44, 96), (92, 128, 190), (30, 40, 80), 7, (.5, .3, .6, (60, 80, 100))), 'xx_flamelotus': ((70, 22, 40), (196, 74, 44), (64, 20, 30), 3, (.5, .4, .6, (90, 60, 20))), 'xx_herbalist': ((38, 74, 70), (110, 150, 104), (28, 52, 44), 4, (.6, .3, .6, (60, 60, 30))), 'xx_jadesword': ((40, 66, 96), (104, 150, 168), (30, 56, 74), 5, (.4, .3, .6, (60, 60, 60))), 'xx_harmony': ((52, 40, 84), (176, 130, 96), (44, 34, 60), 6, (.5, .28, .6, (90, 70, 40)))}
for k, s in SRC.items():
    if s: cut(s, f'{OUT}/{k}.png', *BG[k])
    else: print('no source for', k)
if os.path.exists(GOL): lava(GOL, f'{OUT}/gl_moss.png')
