#!/usr/bin/env python3
# v84: ten-frame loops for the painted legendary cards. The figure breathes, the edges drift, bright things flicker, and motes rise.
# Usage: live_v84.py <web dir with index.html and art css> <out dir>   -> <out>/<id>.png strips of ten 224x249 frames, and first frames
import sys, re, json, io, os, base64, glob
import numpy as np, cv2
SRC, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True); h = open(SRC+'/index.html').read()
A = json.loads(re.search(r'^const ART = (\{.*?\});', h, re.M)[1]); css = ''.join(open(f).read() for f in sorted(glob.glob(SRC+'/art*.css')))
W, H, N = 224, 249, 10
# colour of the motes, how far the picture sways, where the figure's centre is
SET = {'phoenix': ((90, 190, 255), 1.5, .5), 'dragon': ((70, 150, 255), 1.2, .5), 'spiderq': ((150, 255, 170), 1, .45), 'lich': ((255, 220, 120), 1.1, .45), 'c_golem': ((130, 255, 190), .8, .5), 'dawn_priestess': ((255, 236, 200), 1.1, .42), 'dawn_champion': ((130, 220, 255), .9, .45), 'kraken': ((255, 210, 130), 1.7, .5),
 'xx_harmony': ((180, 250, 200), 1, .45), 'gl_moss': ((60, 140, 255), .8, .5), 'my_kraken': ((255, 220, 140), 1.7, .5), 'my_serpent': ((255, 220, 140), 1.7, .5), 'my_hare': ((160, 240, 255), 1.1, .5), 'my_knight': ((150, 235, 255), 1, .45), 'my_reaper': ((255, 170, 200), 1.2, .45), 'my_wraith': ((255, 210, 170), 1.6, .45), 'my_blade': ((230, 190, 255), 1.1, .45), 'my_shogun': ((90, 120, 255), 1.1, .45)}
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
for k, (col, amp, cy) in SET.items():
    m = re.search(r'\.a-'+re.escape(k)+r'(?=[,{])[^{}]*\{background-image:url\(["\']?data:image/\w+;base64,([^)"\']+)', css); im = cv2.imdecode(np.frombuffer(base64.b64decode(m[1]), np.uint8), cv2.IMREAD_UNCHANGED)
    if im.shape[2] == 4: a = im[..., 3:]/255.; im = (im[..., :3]*a+np.array((40, 30, 24))*(1-a)).astype(np.uint8)
    if k in ('c_golem', 'gl_moss'): im = im[:int(im.shape[0]*.875)]   # the sheet's next figure shows under this one
    ih, iw = im.shape[:2]
    if iw/ih > .9: w2 = int(ih*.9); x0 = (iw-w2)//2; im = im[:, x0:x0+w2]
    else: h2 = int(iw/.9); y0 = int((ih-h2)*(.04 if ih/iw > 1.5 else .3)); im = im[y0:y0+h2]
    im = cv2.resize(im, (W, H), interpolation=cv2.INTER_AREA if im.shape[1] > W else cv2.INTER_CUBIC)
    r2 = ((xx-W/2)/(W*.42))**2+((yy-H*cy)/(H*.46))**2; body = np.exp(-r2*1.1); edge = 1-body; hsv = cv2.cvtColor(im, cv2.COLOR_BGR2HSV).astype(np.float32); lum = hsv[..., 2]/255; hot = np.clip((lum-.72)/.28, 0, 1)*np.clip(hsv[..., 1]/110, .25, 1); hot = cv2.GaussianBlur(hot, (0, 0), 1.2); halo = cv2.GaussianBlur(im.astype(np.float32)*hot[..., None], (0, 0), 9)
    rng = np.random.default_rng(abs(hash(k)) % 1 + len(k)*7+ord(k[-1])); M = [(rng.uniform(6, W-6), rng.uniform(0, 1), rng.integers(1, 3), rng.uniform(3, 9), rng.uniform(0, 6.28), rng.integers(1, 3)) for _ in range(22)]
    strip = np.zeros((H, W*N, 3), np.uint8)
    for i in range(N):
        t = i/N*2*np.pi; br = np.sin(t); zoom = 1.035+.012*br*body
        dx = amp*(1.9*edge*np.sin(t+yy/26)+.9*body*np.sin(t+yy/60)); dy = amp*(1.3*edge*np.sin(t+xx/31+1.3)-1.5*body*br*np.clip(1-yy/H, 0, 1))
        f = cv2.remap(im, ((xx-W/2)/zoom+W/2+dx).astype(np.float32), ((yy-H*.55)/zoom+H*.55+dy).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
        f = cv2.addWeighted(f.astype(np.float32), 1, halo, .30+.24*np.sin(t+.8), 0)
        for x, p, sp, sw, ph, sz in M:
            q = (p+i/N*sp) % 1; y = H*(1.04-q*1.08); a = np.sin(np.pi*q)*.95; X, Y = int(x+sw*np.sin(ph+t)), int(y)
            if 1 <= X < W-3 and 1 <= Y < H-3: f[Y:Y+sz+1, X:X+sz+1] = f[Y:Y+sz+1, X:X+sz+1]*(1-a)+np.array(col, np.float32)*a
        strip[:, i*W:(i+1)*W] = np.clip(f, 0, 255)
    cv2.imwrite(f'{OUT}/{k}.png', strip)
print(len(SET), 'loops')
