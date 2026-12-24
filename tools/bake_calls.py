#!/usr/bin/env python3
"""Makes the wild animals' calls (v2.9) from scratch: art/sfx/crow, gull, frog, deer (.ogg).  python3 -I tools/bake_calls.py project/art/sfx"""
import sys, subprocess, tempfile, os, wave
import numpy as np
OUT = sys.argv[1]; SR = 32000; R = np.random.RandomState(4)
def voice(f, dur, harm, rough=0.0, breath=0.05, att=.02, rel=.08, bands=((1200, .5),)):      # a buzzing source through a couple of throat resonances
    n = int(SR * dur); t = np.arange(n) / SR; f0 = np.interp(t / dur, np.linspace(0, 1, len(f)), f); f0 = f0 * (1 + rough * np.interp(np.arange(n), np.arange(0, n + 200, 200), R.randn(n // 200 + 2)[:len(np.arange(0, n + 200, 200))])); ph = np.cumsum(f0) / SR * 2 * np.pi
    x = sum(np.sin(ph * k) / k ** harm for k in range(1, 24) if f[0] * k < SR * .45); x = x / np.abs(x).max() + breath * R.randn(n); X = np.fft.rfft(x); fr = np.fft.rfftfreq(n, 1 / SR); g = sum(a * np.exp(-((fr - c) / (c * .35)) ** 2) for c, a in bands) + .08; x = np.fft.irfft(X * g, n)
    e = np.minimum(1, t / att) * np.minimum(1, (dur - t) / rel); return x * e / np.abs(x).max()
gap = lambda d: np.zeros(int(SR * d))
S = {'crow': np.concatenate([np.concatenate([voice([520, 610, 560, 430], .24, .55, .05, .35, bands=((1350, 1), (2300, .5))), gap(.12)]) for _ in range(3)]),
     'gull': np.concatenate([np.concatenate([voice([820, 1250, 1130, 760], d, .9, .012, .06, bands=((1700, 1), (3100, .5))), gap(.07)]) for d in (.42, .26, .22, .20)]),
     'frog': np.concatenate([np.concatenate([voice([210, 250, 240], .10, .35, .03, .10, .01, .03, ((900, 1), (1900, .7))) * a, gap(.045)]) for a in (.6, .9, 1, .9)]),
     'deer': voice([190, 260, 235, 170, 120], .75, .5, .035, .30, .05, .30, ((520, 1), (1100, .6)))}
for k, x in S.items():
    x = np.concatenate([x, gap(.05)]); x = x * (.10 / np.sqrt((x ** 2).mean())); x = np.clip(x, -.95, .95); f = tempfile.mktemp('.wav'); w = wave.open(f, 'wb'); w.setparams((1, 2, SR, 0, 'NONE', '')); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f, '-c:a', 'libvorbis', '-q:a', '3', '%s/%s.ogg' % (OUT, k)], check=True); os.remove(f); print(k, round(len(x) / SR, 2))
