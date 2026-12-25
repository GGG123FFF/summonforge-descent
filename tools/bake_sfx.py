#!/usr/bin/env python3
"""The game's sounds (v1.7). Recordings from the Ninja Adventure pack (CC0), cut, filtered and layered with noise and
ringing made here: art/sfx/<name>_1.ogg, _2, _3 are takes of one sound (sfx.gd never plays the same one twice running),
amb_*.ogg are loops. Loudness is set by class so nothing jumps out; the report at the end lists it.
  python3 -I tools/bake_sfx.py <folder of the pack's wavs> <project/art/sfx> [name ...]"""
import sys, os, subprocess, tempfile, warnings
warnings.filterwarnings('ignore')
import numpy as np
from scipy import signal
from scipy.io import wavfile
SRC, OUT = sys.argv[1:3]; ONLY = sys.argv[3:]; SR = 44100
rng = np.random.RandomState(7); REP = []
def load(n):
    sr, x = wavfile.read('%s/%s.wav' % (SRC, n)); x = x.astype('float64') / 32768.0
    if x.ndim > 1: x = x.mean(1)
    x -= x.mean(); return x / max(1e-9, np.abs(x).max())
def T(d): return np.arange(int(SR * d)) / SR
def bp(x, lo=None, hi=None, o=2):
    if lo: x = signal.sosfilt(signal.butter(o, lo, 'hp', fs=SR, output='sos'), x)
    if hi: x = signal.sosfilt(signal.butter(o, min(hi, SR * .47), 'lp', fs=SR, output='sos'), x)
    return x
def noise(d): return rng.randn(int(SR * d))
def dec(d, tau, att=0.001): t = T(d); return np.minimum(1, t / att) * np.exp(-t / tau)
def pitch(x, k): return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)
def ring(freqs, taus, amps, d=.6): t = T(d); return sum(a * np.sin(2 * np.pi * f * t + rng.rand() * 6) * np.exp(-t / u) for f, u, a in zip(freqs, taus, amps)) * np.minimum(1, t / .0008)
def mix(*parts):
    """parts: (sound, gain, start in seconds)"""
    n = max(len(p[0]) + int(p[2] * SR) for p in parts); o = np.zeros(n)
    for x, g, at in parts: i = int(at * SR); o[i:i + len(x)] += x * g
    return o
def grains(d, n, f, tau, spread=1.0, shape=None):
    """a crunch: n tiny filtered clicks scattered over d seconds"""
    o = np.zeros(int(SR * (d + .06)))
    for k in range(n):
        u = rng.rand() ** (1.0 if shape is None else shape); i = int(u * d * SR); g = noise(.03) * dec(.03, tau * rng.uniform(.5, 1.5)); g = bp(g, f[0] * rng.uniform(.8, 1.25), f[1] * rng.uniform(.8, 1.25)); o[i:i + len(g)] += g * rng.uniform(.25, 1) * spread
    return o / max(1e-9, np.abs(o).max())
def swell(d, up): t = T(d); return np.where(t < up, (t / up) ** 2, np.exp(-(t - up) / (d * .22)))
def loud(x):
    """how loud it seems: the loudest 60 ms, with the low end taken off the way an ear (and a Deck speaker) does"""
    y = bp(x, 250, 12000); n = int(SR * .06); y = np.pad(y, (0, max(0, n - len(y)))); return 10 * np.log10(np.convolve(y ** 2, np.ones(n) / n, 'valid').max() + 1e-12)
def save(name, x, lv, q=3, fade=.012, loop=False):
    if ONLY and not any(name.startswith(o) for o in ONLY): return
    x = np.asarray(x); x = x - x.mean()
    if not loop:
        e = np.abs(x); k = np.nonzero(e > e.max() * .0035)[0]; x = x[max(0, k[0] - 20):k[-1] + 1].copy(); n = min(len(x) // 3, int(SR * fade)); x[-n:] *= np.linspace(1, 0, n); x[:30] *= np.linspace(0, 1, 30)
        g = 10 ** ((lv - loud(x)) / 20)
    else: y = bp(x, 150, 12000); g = 10 ** ((lv - 10 * np.log10((y ** 2).mean())) / 20)
    x = x * g; pk = np.abs(x).max()
    if pk > .6: x = np.tanh(x / .6) * .6      # a soft ceiling
    w = tempfile.mktemp('.wav'); wavfile.write(w, SR, (x.clip(-1, 1) * 32767).astype('int16'))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', w, '-ac', '1', '-ar', '44100' if not loop else '32000', '-c:a', 'libvorbis', '-q:a', str(q), '%s/%s.ogg' % (OUT, name)], check=True); os.remove(w)
    REP.append((name, len(x) / SR, 20 * np.log10(max(np.abs(x).max(), 1e-9)), loud(x)))
def takes(name, f, lv, n=3):
    for i in range(n): save('%s_%d' % (name, i + 1), f(i), lv)
TOOL, HIT, STEP, SOFT, UI = -19, -17, -29, -23, -20
J = lambda a, b: rng.uniform(a, b)

# ---------------------------------------------------------------- tools: what the blow lands on
thud = lambda f=90, d=.22: np.sin(2 * np.pi * np.cumsum(f * (1 + 1.6 * np.exp(-T(d) / .018))) / SR) * dec(d, d * .28)
takes('hoe', lambda i: mix((thud(J(80, 105)), .9, 0), (bp(noise(.16) * dec(.16, .03), 180, 1500), .5, 0), (grains(.16, 26, (700, 3800), .004, shape=1.6), .7, .012), (load('Impact4'), .35, 0)), TOOL)
takes('dig', lambda i: mix((bp(noise(.30) * swell(.30, .10), 900, 5200) * (1 + .5 * np.sin(T(.30) * J(170, 230))), .5, 0), (grains(.22, 40, (900, 4600), .003), .7, .03), (thud(J(70, 90), .2), .7, .11), (grains(.16, 18, (500, 2600), .006), .5, .17)), TOOL)
wood = lambda f: ring([f, f * 2.32, f * 3.9, f * 5.6], [.055, .030, .016, .009], [1, .6, .35, .2], .25)
takes('chop', lambda i: mix((wood(J(190, 235)), .9, 0), (bp(load('Impact'), 120, 3000), .6, 0), (bp(noise(.03) * dec(.03, .004), 1500, 7000), .8, 0), (grains(.18, 14, (1500, 5000), .003, shape=2), .35, .03)), TOOL)
save('tree_fall', mix((np.concatenate([grains(.55, 9, (500, 2400), .010), np.zeros(10)]), .5, 0), (bp(noise(.9) * swell(.9, .62), 700, 5200), .55, .35), (thud(58, .5), 1.2, .98), (load('Impact3'), .8, .98), (grains(.5, 60, (900, 5000), .005, shape=2), .6, .98), (wood(150), .6, .99)), TOOL + 2)
stone = lambda f: ring([f, f * 1.47, f * 2.09, f * 2.9], [.020, .015, .011, .008], [1, .8, .6, .4], .12)
takes('rock', lambda i: mix((stone(J(900, 1150)), .8, 0), (bp(noise(.05) * dec(.05, .006), 1200, 9000), .9, 0), (thud(130, .12), .6, 0), (ring([J(2300, 2700), J(3700, 4100), 5650], [.10, .07, .04], [1, .7, .4], .4), .16, .001), (grains(.26, 22, (1400, 6200), .003, shape=1.8), .5, .03)), TOOL)
save('rock_break', mix((stone(700), .8, 0), (thud(74, .3), 1.0, 0), (load('Impact5'), .7, 0), (grains(.55, 70, (700, 5200), .006, shape=2.2), .9, .02)), TOOL + 2)
takes('water', lambda i: mix((bp(noise(.62) * swell(.62, .16), 1500, 8000), .30, 0), *[(ring([J(900, 2600)], [.016], [1], .05), .30 * J(.4, 1), J(.05, .55)) for _ in range(26)], (pitch(load(['Water6', 'Water7', 'Water8'][i]), J(.9, 1.1)), .5, .08)), TOOL)
blades = lambda d=.24: bp(noise(d) * swell(d, d * .35), 2400, 9500)
takes('harvest', lambda i: mix((blades(.2), .8, 0), (load('Grass'), .7, .03), (grains(.14, 16, (1800, 7000), .002), .6, .05), (wood(J(380, 460)), .20, .09)), TOOL)
takes('plant', lambda i: mix((grains(.16, 20, (900, 4200), .004, shape=1.3), .8, 0), (thud(120, .10), .35, .02), (load('Grass2'), .5, .03)), SOFT)
takes('swish', lambda i: mix((bp(noise(.26) * swell(.26, .11), 500, 3600), 1.0, 0), (load('Whoosh'), .5, .02)), SOFT)
takes('catch', lambda i: mix((pitch(load(['Water1', 'Water10', 'Water9'][i]), 1.0), .7, 0), (bp(noise(.3) * swell(.3, .07), 1200, 7000), .4, 0), (ring([880 * k for k in (1, 1.5)], [.12, .09], [1, .5], .4), .16, .12)), TOOL)
takes('cast', lambda i: mix((bp(noise(.30) * swell(.30, .16), 1400, 8000), .6, 0), *[(bp(noise(.006), 2500, 8000), .5, .14 + k * .012 + k * k * .0006) for k in range(18)]), SOFT)
takes('reel', lambda i: mix(*[(ring([J(2600, 3000)], [.004], [1], .02), 1, k * .034) for k in range(7)]), SOFT - 4)
save('snap', mix((bp(noise(.02) * dec(.02, .003), 1500, 9000), 1, 0), (ring([1300, 900], [.05, .07], [1, .8], .2), .5, .004)), SOFT)
# a better tool rings: copper dull, iron clean, gold bright, iridium with a shimmer after it
for i, (f, u, a) in enumerate([([1050, 2310], [.05, .03], [1, .4]), ([1580, 3480, 5200], [.13, .08, .05], [1, .5, .25]), ([2093, 3140, 5230], [.24, .17, .10], [1, .6, .35]), ([2637, 3951, 5274, 7040], [.42, .34, .26, .15], [1, .7, .5, .3])]):
    x = ring(f, u, a, 1.0)
    if i == 3: x = x * (1 + .35 * np.sin(2 * np.pi * 9 * T(1.0)))
    save('edge_%d' % (i + 1), x, -30)

# ---------------------------------------------------------------- feet, by what's under them
takes('step_grass', lambda i: mix((bp(noise(.10) * swell(.10, .03), 1500, 7000), .5, 0), (grains(.08, 9, (1600, 6200), .002), .5, 0), (thud(95, .07), .45, 0)), STEP, 4)
takes('step_dirt', lambda i: mix((thud(J(100, 125), .08), .9, 0), (grains(.07, 10, (700, 3200), .003), .6, 0)), STEP, 4)
takes('step_stone', lambda i: mix((stone(J(520, 640)), .55, 0), (bp(noise(.03) * dec(.03, .004), 1400, 6500), .5, 0), (thud(140, .05), .6, 0)), STEP, 4)
takes('step_wood', lambda i: mix((wood(J(130, 165)), .9, 0), (bp(noise(.02) * dec(.02, .003), 900, 4000), .35, 0)), STEP, 4)
takes('step_sand', lambda i: mix((bp(noise(.15) * swell(.15, .05), 1100, 5200), .7, 0), (thud(80, .07), .4, .01)), STEP, 4)
takes('step_snow', lambda i: mix((grains(.15, 34, (900, 3600), .004), .8, 0), (bp(noise(.16) * swell(.16, .07), 500, 2200), .4, 0)), STEP, 4)
takes('step_wet', lambda i: mix((pitch(load(['Water5', 'Water6', 'Water7', 'Water8'][i]), J(1.0, 1.3)), .5, 0), (bp(noise(.12) * swell(.12, .03), 900, 6000), .5, 0)), STEP + 1, 4)

# ---------------------------------------------------------------- blades and what they meet
takes('slash', lambda i: mix((load(['Slash2', 'Slash3', 'Slash5'][i]), .8, 0), (bp(noise(.18) * swell(.18, .06), 900, 5200), .5, 0), (ring([J(3000, 3400), J(5200, 5600)], [.07, .05], [1, .5], .25), .07, .03)), HIT - 2)
takes('stab', lambda i: mix((bp(noise(.12) * swell(.12, .04), 1600, 9000), .8, 0), (load('Sword2'), .5, .01), (ring([J(2500, 2800)], [.06], [1], .2), .08, .03)), HIT - 2, 2)
save('heave', mix((bp(noise(.42) * swell(.42, .24), 220, 1700), 1, 0), (load('Whoosh2'), .4, .06)), HIT - 3)
save('slam', mix((thud(52, .5), 1.3, 0), (load('Impact3'), .9, 0), (load('Explosion3'), .35, 0), (grains(.5, 55, (600, 4200), .006, shape=2.2), .7, .02), (stone(520), .5, 0)), HIT + 1)
takes('hit', lambda i: mix((load(['Hit7', 'Impact', 'Impact2'][i]), .8, 0), (thud(J(110, 140), .12), .8, 0), (bp(noise(.05) * dec(.05, .01), 700, 4500), .6, 0)), HIT)
takes('kill', lambda i: mix((load(['Hit1', 'Hit5'][i]), .8, 0), (thud(70, .28), .9, 0), (grains(.34, 30, (900, 5200), .006, shape=1.8), .5, .04), (bp(noise(.3) * dec(.3, .09), 400, 2600), .4, .02)), HIT, 2)
takes('hurt', lambda i: mix((load('Hit3'), .7, 0), (thud(95, .2), 1.0, 0), (load('Impact4'), .5, 0)), HIT, 2)
clang = lambda f, k=1.0: ring([f, f * 1.51, f * 2.27, f * 3.36, f * 4.11], [.22 * k, .16 * k, .11 * k, .07 * k, .05 * k], [1, .8, .6, .4, .3], .9)
takes('block', lambda i: mix((clang(J(520, 580), .6), .5, 0), (bp(noise(.03) * dec(.03, .005), 1200, 8000), .8, 0), (thud(130, .1), .7, 0)), HIT, 2)
save('parry', mix((clang(1180, 1.6), .55, 0), (bp(noise(.03) * dec(.03, .004), 2500, 11000), .9, 0), (ring([2360, 3540, 4720], [.5, .4, .3], [1, .6, .4], 1.1), .22, .02)), HIT)
save('bow_draw', mix((grains(.34, 16, (400, 1900), .009), .7, 0), (bp(noise(.36) * np.linspace(.2, 1, int(SR * .36)), 300, 1300), .2, 0)), -29)
takes('bow', lambda i: mix((ring([J(170, 190), 370, 560], [.07, .045, .03], [1, .6, .3], .3), .8, 0), (bp(noise(.22) * swell(.22, .02), 1800, 8000), .5, .01)), HIT - 2, 2)
takes('arrow', lambda i: mix((wood(J(260, 330)), .8, 0), (bp(noise(.02) * dec(.02, .003), 1500, 8000), .7, 0)), HIT - 3, 2)
takes('crate', lambda i: mix((wood(J(150, 180)), .9, 0), (wood(J(240, 300)), .6, .03), (wood(J(330, 390)), .5, .07), (grains(.30, 30, (900, 4800), .005, shape=1.7), .7, .01), (load('Impact4'), .5, 0)), HIT, 2)
takes('shot', lambda i: mix((load(['Fireball', 'Fireball2'][i]), .7, 0), (bp(noise(.2) * swell(.2, .04), 700, 5000), .4, 0)), HIT - 5, 2)
takes('roll', lambda i: mix((bp(noise(.28) * swell(.28, .09), 300, 2600), .9, 0), (thud(85, .1), .5, .16), (grains(.12, 10, (800, 3600), .004), .4, .16)), SOFT, 2)
save('chest', mix((ring([310, 640], [.03, .02], [1, .6], .1), .6, 0), (np.interp(T(.42), [0, .42], [1, .2]) * np.sign(np.sin(2 * np.pi * np.cumsum(np.interp(T(.42), [0, .42], [38, 62])) / SR)) * bp(noise(.42), 300, 1800), .35, .05), (wood(170), .8, .46), (ring([1568, 2093, 2637, 3136], [.35, .32, .3, .28], [1, .8, .7, .6], .9), .16, .5)), SOFT + 2)
save('gate', mix((bp(noise(.9) * swell(.9, .5), 90, 700) * (1 + .7 * np.sign(np.sin(2 * np.pi * 13 * T(.9)))), .8, 0), (clang(210, .8), .5, .84), (thud(60, .3), 1, .84)), HIT)
save('lever', mix((clang(420, .3), .5, 0), (wood(200), .8, .10), (clang(330, .4), .5, .13)), HIT - 2)
save('stairs', mix(*[(stone(520 - k * 36), .9 - k * .14, k * .15) for k in range(5)], *[(thud(120 - k * 8, .12), .7 - k * .1, k * .15) for k in range(5)]), SOFT)
roar = lambda f, d: bp(signal.sawtooth(2 * np.pi * np.cumsum(f * (1 + .10 * np.sin(2 * np.pi * 5.3 * T(d)) + .03 * bp(noise(d), None, 60) * 8) * np.interp(T(d), [0, d * .25, d], [.8, 1.15, .6])) / SR), 70, 900) * swell(d, d * .3)
save('boss', mix((roar(62, 1.5), 1.0, 0), (roar(93, 1.4), .6, .03), (bp(noise(1.5) * swell(1.5, .45), 150, 1900), .35, 0), (thud(44, .7), 1.0, .05)), HIT + 1)
save('eat', mix(*[(grains(.07, 12, (900, 4200), .004), 1, k * .13) for k in range(3)]), SOFT)

# ---------------------------------------------------------------- doors, people, creatures
takes('door', lambda i: mix((wood(J(120, 145)), .8, 0), (ring([J(900, 1100), 1900], [.02, .014], [1, .6], .06), .4, .02), (bp(noise(.25) * swell(.25, .14), 250, 1300) * (1 + .6 * np.sin(2 * np.pi * 23 * T(.25))), .30, .05), (wood(105), .8, .33)), SOFT + 1, 2)
hen = lambda f: bp(signal.sawtooth(2 * np.pi * np.cumsum(f * np.interp(T(.12), [0, .03, .12], [.8, 1.25, .9])) / SR), 500, 3200) * np.hanning(int(SR * .12))
save('hen', mix((hen(430), .7, 0), (hen(410), .6, .17), (hen(560), 1, .33)), SOFT)
low = lambda f, d: bp(signal.sawtooth(2 * np.pi * np.cumsum(f * np.interp(T(d), [0, d * .3, d], [.86, 1.05, .82]) * (1 + .012 * np.sin(2 * np.pi * 6 * T(d)))) / SR), 110, 850, 3) * np.interp(T(d), [0, .08, d * .7, d], [0, 1, .8, 0])
save('cow', low(118, .95), SOFT); save('sheep', bp(signal.sawtooth(2 * np.pi * np.cumsum(330 * (1 + .05 * np.sign(np.sin(2 * np.pi * 13 * T(.6))))) / SR), 450, 2400) * np.interp(T(.6), [0, .04, .4, .6], [0, 1, .7, 0]), SOFT)
save('pig', mix((bp(noise(.13) * np.hanning(int(SR * .13)), 250, 1300) * (1 + .9 * np.sign(np.sin(2 * np.pi * 46 * T(.13)))), 1, 0), (bp(noise(.17) * np.hanning(int(SR * .17)), 220, 1100) * (1 + .9 * np.sign(np.sin(2 * np.pi * 41 * T(.17)))), 1, .2)), SOFT)
save('bell', mix((ring([392, 784 * 1.01, 1176 * 1.02, 1568 * 1.04, 2350], [1.6, 1.1, .7, .45, .25], [1, .7, .5, .3, .2], 3.0), .9, 0), (stone(1200), .3, 0)), SOFT + 1)
save('fanfare', mix((ring([523, 1046], [.18, .1], [1, .4], .3), .6, 0), (ring([659, 1318], [.18, .1], [1, .4], .3), .6, .10), (ring([784, 1568], [.5, .3], [1, .4], .8), .8, .20)), UI)

# ---------------------------------------------------------------- places: loops. The end is folded over the start, so there's no seam
def loop(x, over=1.0):
    n = int(SR * over); a = np.sqrt(np.linspace(0, 1, n)); y = x[:-n].copy(); y[:n] = y[:n] * a + x[-n:] * a[::-1]; return y
def scat(d, n, f, lo=0.0):
    o = np.zeros(int(SR * d))
    for _ in range(n): x = f(); i = rng.randint(int(lo * SR), len(o) - len(x)); o[i:i + len(x)] += x
    return o
def warble(f0, f1, d, wob=0, k=3): t = T(d); f = np.interp(t, [0, d], [f0, f1]) * (1 + wob * np.sin(2 * np.pi * k / d * t)); return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.hanning(len(t))
def song():
    k = rng.randint(4); g = J(.25, 1)
    if k == 0: f = J(3000, 4200); return np.concatenate([np.concatenate([warble(f * J(.95, 1.1), f * J(.8, 1.0), J(.05, .09)), np.zeros(int(SR * J(.03, .06)))]) for _ in range(rng.randint(3, 7))]) * g
    if k == 1: f = J(2200, 2900); return np.concatenate([warble(f * 1.25, f, .14), np.zeros(int(SR * .07)), warble(f, f * .92, .24, .02, 5)]) * g
    if k == 2: f = J(4200, 5600); return warble(f, f * J(.8, 1.1), J(.3, .6), .08, rng.randint(7, 14)) * g * .7
    return pitch(load('Bird'), J(.75, 1.2)) * g
breeze = lambda d, lo, hi, dep=.5: bp(noise(d), lo, hi) * (1 - dep + dep * (.5 + .5 * np.sin(2 * np.pi * T(d) / d * 2 + 1)) * (.6 + .4 * np.sin(2 * np.pi * T(d) / d * 5)))
AMB = -34
save('amb_day', loop(breeze(17, 250, 1500) * .10 + scat(17, 20, song) * .30), AMB, 2, loop=True)
def cricket(): f = J(4100, 4700); g = J(.3, 1); return np.concatenate([np.concatenate([np.sin(2 * np.pi * f * T(.016)) * np.hanning(int(SR * .016)), np.zeros(int(SR * .016))]) for _ in range(rng.randint(3, 5) * 3)]) * g
save('amb_night', loop(breeze(15, 180, 800) * .10 + scat(15, 46, cricket) * .22 + scat(15, 3, lambda: np.concatenate([warble(430, 400, .22), np.zeros(4000), warble(430, 370, .42, .015, 6)]) * J(.3, .6))), AMB - 1, 2, loop=True)
riv = load('River'); save('amb_river', loop(bp(riv, 180, 7000)[:int(SR * 13)] + bp(noise(13), 600, 3400) * .05), AMB + 1, 2, loop=True)
w2 = load('Wind2'); save('amb_wind', loop(bp(w2, 160, 2600)[:int(SR * 14)] * 1.0 + breeze(14, 500, 1700, .8) * .10), AMB, 2, loop=True)
save('amb_desert', loop(breeze(14, 700, 4200, .85) * .22 + bp(w2, 200, 900)[int(SR * 3):int(SR * 17)] * .35), AMB - 1, 2, loop=True)
def drip(): f = J(900, 1900); x = ring([f, f * 1.5], [.03, .02], [1, .3], .9) * J(.3, 1); e = np.zeros_like(x); [np.add(e[int(SR * k):], x[:len(x) - int(SR * k)] * g, out=e[int(SR * k):]) for k, g in ((.11, .4), (.23, .25), (.37, .14), (.55, .08))]; return x + e
save('amb_cave', loop(bp(noise(16), 60, 420) * .5 * (1 + .3 * np.sin(2 * np.pi * T(16) / 8)) + scat(16, 15, drip) * .5), AMB - 1, 2, loop=True)
save('amb_fire', loop(bp(noise(9), 90, 700) * .20 * (1 + .4 * np.sin(2 * np.pi * T(9) / 1.5)) + scat(9, 90, lambda: bp(noise(.02) * dec(.02, .002), 900, 7000) * J(.1, 1) ** 2) * .9), AMB, 2, loop=True)
def croak(): f = J(85, 130); d = J(.18, .4); return bp(np.sign(np.sin(2 * np.pi * f * .25 * T(d))) * np.sin(2 * np.pi * f * 5 * T(d)), 250, 1500) * np.hanning(int(SR * d)) * J(.3, 1)
save('amb_fen', loop(breeze(15, 200, 900) * .12 + scat(15, 26, croak) * .28 + scat(15, 14, lambda: pitch(load('Bubble2'), J(.8, 1.4)) * J(.05, .2)) + scat(15, 12, cricket) * .10), AMB - 1, 2, loop=True)
def gull(): f = J(1250, 1650); return np.concatenate([np.concatenate([bp(signal.sawtooth(2 * np.pi * np.cumsum(np.interp(T(.3), [0, .08, .3], [f * .8, f * 1.2, f * .75])) / SR), 900, 4200) * np.hanning(int(SR * .3)), np.zeros(int(SR * .1))]) for _ in range(rng.randint(2, 5))]) * J(.15, .6)
save('amb_quay', loop(bp(load('Wave'), 120, 7000)[:int(SR * 14.3)] * .8 + scat(14.3, 6, gull) * .16 + scat(14.3, 9, lambda: wood(J(90, 130)) * J(.1, .4)) * .25), AMB + 1, 2, loop=True)
save('amb_lava', loop(bp(noise(12), 40, 300) * .6 * (1 + .4 * np.sin(2 * np.pi * T(12) / 4)) + scat(12, 20, lambda: pitch(load('Bubble2'), J(.35, .6)) * J(.2, .8)) * .5 + scat(12, 40, lambda: bp(noise(.02) * dec(.02, .002), 900, 6000) * J(.05, .7)) * .5), AMB, 2, loop=True)
r = load('Storm'); rain = bp(noise(11), 500, 6500) * .16 * (1 + .12 * np.sin(2 * np.pi * T(11) / 5.5)); drops = scat(11, 420, lambda: bp(noise(.012) * dec(.012, .002), 1500, 9000) * J(.1, .8)) * .22
save('rain', loop(rain + drops), AMB + 4, 2, loop=True); save('amb_rain_in', loop(bp(rain + drops * .6, 100, 900) + scat(11, 70, lambda: wood(J(300, 520)) * J(.02, .12))), AMB + 1, 2, loop=True)
save('storm', loop((rain * 1.35 + drops) + bp(w2, 160, 1500)[:int(SR * 11)] * .20), AMB + 6, 2, loop=True)
# clips kept from before, brought to the same loudness (they ran from inaudible to thunder in your ear)
def old(n): return np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', '%s/%s.ogg' % (OUT, n), '-f', 'f32le', '-ac', '1', '-ar', str(SR), '-'], capture_output=True).stdout, 'float32').astype('float64')
KEEP = {'accept': UI - 2, 'cancel': UI - 2, 'move': UI - 5, 'open': UI - 3, 'coin': UI, 'gold': UI, 'secret': UI + 1, 'levelup': UI + 1, 'success': UI, 'over': UI, 'heal': UI, 'magic': HIT - 2, 'power': HIT - 1, 'boom': HIT + 3, 'fire': HIT - 2, 'splash': SOFT + 1, 'bite': UI, 'dog': SOFT, 'duck': SOFT, 'bird': SOFT - 6}
for n, lv in KEEP.items():
    if os.path.exists('%s/%s.ogg' % (OUT, n)):
        x = old(n)
        if abs(loud(x) - lv) > .7: save(n, x, lv, 4)
# ---------------------------------------------------------------- v4.5: what a foe's about to do. Each kind has its own, so you can tell without looking
CUE = HIT - 2
growl = lambda f, d, hz, lo=90, hi=1500: bp(signal.sawtooth(2 * np.pi * np.cumsum(f * np.interp(T(d), [0, d * .7, d], [.85, 1.3, 1.1])) / SR) * (1 + .8 * np.sign(np.sin(2 * np.pi * hz * T(d)))), lo, hi) * np.interp(T(d), [0, d * .75, d], [.15, 1, 0])
takes('foe_grunt', lambda i: mix((growl(J(135, 165), .34, J(26, 32)), .8, 0), (bp(noise(.30) * swell(.30, .2), 500, 2600), .35, 0)), CUE, 3)
takes('foe_brute', lambda i: mix((growl(J(66, 78), .62, J(17, 20), 60, 900), 1.0, 0), (bp(noise(.6) * swell(.6, .4), 160, 1300), .5, 0), (thud(55, .25), .7, .02)), CUE + 1, 2)
takes('foe_hound', lambda i: mix((growl(J(190, 220), .40, J(36, 42), 200, 2400), .9, 0), (bp(noise(.1) * dec(.1, .03), 900, 5000), .4, .32)), CUE, 2)
takes('foe_bat', lambda i: mix((warble(J(2900, 3300), J(1900, 2200), .16, .06, 5), .8, 0), (warble(J(3300, 3700), J(2200, 2500), .15, .06, 5), .8, .13), (bp(noise(.3) * swell(.3, .12), 1500, 6000), .2, 0)), CUE - 2, 2)
save('foe_eye', mix((warble(240, 760, .8, .03, 9), .9, 0), (warble(363, 1150, .8, .03, 9), .4, 0), (bp(noise(.8) * swell(.8, .6), 900, 4000), .12, 0)), CUE - 1)
save('foe_wisp', mix(*[(ring([f, f * 2.01], [.16, .08], [1, .4], .4), .7, k * .11) for k, f in enumerate([620, 780, 930, 1170])]), CUE - 2)
takes('foe_shield', lambda i: mix((clang(J(290, 330), .35), .5, 0), (bp(noise(.36) * swell(.36, .26), 1400, 6500) * (1 + .6 * np.sin(2 * np.pi * 47 * T(.36))), .5, .02)), CUE - 1, 2)
takes('foe_miss', lambda i: mix((bp(noise(.26) * swell(.26, .09), 260, 2100), 1.0, 0), (pitch(load('Whoosh'), J(.72, .85)), .5, .01)), SOFT + 1, 2)
takes('foe_rush', lambda i: mix(*[(thud(J(70, 95), .11), .9 - k * .08, k * .075) for k in range(6)], (bp(noise(.5) * swell(.5, .2), 200, 1600), .5, 0)), CUE, 2)
save('foe_see', mix((growl(210, .11, 40, 200, 2600), .7, 0), (growl(300, .17, 40, 250, 3000), .9, .11)), CUE - 1)
save('boss_wind', mix((roar(78, .75), 1.0, 0), (roar(117, .7), .5, .02), (bp(noise(.75) * swell(.75, .5), 150, 1700), .35, 0)), HIT)
save('vent', mix((bp(noise(1.05) * swell(1.05, .95), 700, 5200) * (1 + .35 * np.sin(2 * np.pi * 21 * T(1.05))), .7, 0), (grains(1.0, 40, (500, 2400), .008), .4, 0)), SOFT)
# ---------------------------------------------------------------- and the jobs people hand you
takes('saw', lambda i: mix(*[(bp(noise(.19) * np.hanning(int(SR * .19)), 700 + 500 * (k % 2), 4600) * (1 + .7 * np.sign(np.sin(2 * np.pi * J(58, 66) * T(.19)))), .8, k * .23) for k in range(2)]), TOOL, 2)
takes('knock', lambda i: mix((wood(J(150, 175)), 1.0, 0), (thud(J(95, 115), .14), .9, 0), (bp(load('Impact'), 120, 2200), .4, 0)), TOOL, 3)
takes('anvil', lambda i: mix((clang(J(980, 1060), 1.3), .5, 0), (bp(noise(.02) * dec(.02, .004), 2000, 9000), .7, 0), (thud(150, .08), .5, 0)), TOOL, 3)
takes('creak', lambda i: mix((grains(.5, 26, (300, 1500), .011), .8, 0), (bp(noise(.5) * swell(.5, .3), 180, 900) * (1 + .7 * np.sin(2 * np.pi * J(15, 19) * T(.5))), .35, 0)), SOFT + 1, 2)
takes('glass', lambda i: ring([J(2050, 2250), J(3300, 3500), 5900], [.30, .20, .08], [1, .5, .2], .8), SOFT, 2)
print('%-14s %6s %7s %7s' % ('sound', 'secs', 'peak', 'loud'))
for n, d, p, l in REP: print('%-14s %6.2f %7.1f %7.1f' % (n, d, p, l))
