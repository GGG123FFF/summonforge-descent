"""Bakes the Cinder Stair's animated lava: art/lava_lake.png and art/lava_streams.png + art/lava.json (v0.59.1).
One baked pixel is two screen pixels, like the rest of the overworld art. Colours are the Gothicvania lava set.
usage (from the repo root): python3 tools/bake_lava.py"""
import json, os
import numpy as np
from PIL import Image
ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "project", "art")
N = 12                       # frames in the loop
R = np.random.RandomState(7)
RAMP = np.array([(58,20,24),(94,28,28),(142,36,28),(190,46,30),(207,66,43),(226,92,36),(242,130,40),(250,176,60),(255,222,120),(255,248,200)], float)
ROCK = np.array([(18,12,18),(28,20,27),(41,30,37),(58,43,49),(80,61,64),(106,84,82)], float)

def smooth(t): return t*t*t*(t*(t*6-15)+10)
class Noise:
    """periodic 3D gradient noise, 0..1"""
    def __init__(s, px, py, pz, seed):
        r = np.random.RandomState(seed); g = r.normal(size=(pz, py, px, 3)); s.g = g/np.linalg.norm(g, axis=-1, keepdims=True); s.p = (px, py, pz)
    def __call__(s, x, y, z):
        px, py, pz = s.p; z = np.broadcast_to(np.asarray(z, float), np.shape(x))
        xi, yi, zi = np.floor(x).astype(int), np.floor(y).astype(int), np.floor(z).astype(int)
        xf, yf, zf = x-xi, y-yi, z-zi; u, v, w = smooth(xf), smooth(yf), smooth(zf); o = 0
        for a in (0, 1):
            for b in (0, 1):
                for c in (0, 1):
                    g = s.g[(zi+c) % pz, (yi+b) % py, (xi+a) % px]
                    d = g[..., 0]*(xf-a)+g[..., 1]*(yf-b)+g[..., 2]*(zf-c)
                    o = o + d*np.where(a, u, 1-u)*np.where(b, v, 1-v)*np.where(c, w, 1-w)
        return np.clip(o*0.85+0.5, 0, 1)
BAYER = np.array([[0, 2], [3, 1]])/4.0 - 0.375
def ramp(h, cols, yy, xx, dith=0.5):
    k = h*(len(cols)-1) + BAYER[yy % 2, xx % 2]*dith
    return cols[np.clip(np.rint(k), 0, len(cols)-1).astype(int)]

def plates(xx, yy, f, cx, cy, seed, W, H):
    """nearest two crust plates; each plate's centre circles once a loop, so the sheet jostles and closes"""
    r = np.random.RandomState(seed); gx, gy = int(W/cx)+4, int(H/cy)+4
    jx, jy = r.uniform(.12, .88, (gy, gx)), r.uniform(.12, .88, (gy, gx)); ph = r.uniform(0, 6.28, (gy, gx)); am = r.uniform(.3, 1.0, (gy, gx))
    a = 2*np.pi*f/N
    px = (np.arange(gx)[None]+jx-2)*cx+np.cos(ph+a)*am*1.6; py = (np.arange(gy)[:, None]+jy-2)*cy+np.sin(ph+a)*am*1.0
    ix, iy = np.floor(xx/cx).astype(int)+2, np.floor(yy/cy).astype(int)+2
    d1 = np.full(xx.shape, 1e9); d2 = d1.copy(); who = np.zeros(xx.shape, int); ox = np.zeros(xx.shape); oy = np.zeros(xx.shape)
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            u, v = np.clip(ix+dx, 0, gx-1), np.clip(iy+dy, 0, gy-1)
            ex, ey = xx-px[v, u], (yy-py[v, u])*1.45; d = np.hypot(ex, ey)
            n = d < d1; d2 = np.where(n, d1, np.minimum(d2, d)); who = np.where(n, v*gx+u, who); ox = np.where(n, ex, ox); oy = np.where(n, ey, oy); d1 = np.where(n, d, d1)
    return d1, d2, who, ox, oy

# ---------------------------------------------------------------- the lake below the Gate Court
LW, LH = 576, 186            # baked pixels; drawn at 2x from (CIN_X0 - 16, CIN_END - 8)
CLIFF = 17
def lake():
    yy, xx = np.mgrid[0:LH, 0:LW]; x, y = xx.astype(float), yy.astype(float); out = []
    big = Noise(6, 4, 3, 11); mid = Noise(24, 12, 4, 12); fine = Noise(96, 40, 3, 13); edge = Noise(48, 24, 1, 14); live = Noise(18, 11, 2, 15); tone = np.random.RandomState(5).uniform(0, 1, 9000)
    wob = edge(x/12, y/9, 0)*16-8 + edge(x/4.5+9, y/4+3, 0)*7-3.5
    left = 18+wob; right = LW-19+wob; bot = LH-9+wob*.55
    rim = edge(x/7, 0*y+5.5, 0)*5 + edge(x/2.7, 0*y+9.5, 0)*3        # the ragged lip of the court
    top = rim+1; foot = top+CLIFF+edge(x/5, 0*y+2.5, 0)*6
    inside = np.minimum.reduce([x-left, right-x, (bot-y)*1.4, (y-foot)*1.6])
    for cx_, sx_ in ((left+16, -1), (right-16, 1)): cor = ((x-cx_)*sx_ > 0) & (y > bot-14); inside = np.where(cor, np.minimum(inside, 15-np.hypot(x-cx_, (y-bot+14)*1.1)), inside)
    for f in range(N):
        z = 3*f/N
        d1, d2, who, ox, oy = plates(x+(mid(x/24, y/16, 4*f/N)-.5)*5, y, f, 27.0, 14.0, 21, LW, LH)
        b = big(x/96, y/46, z); gap = d2-d1
        # most seams have crusted over to a dull crack; heat gathers in runs between the plates and along the shore
        run = np.clip((live(x/34, y/19, 2*f/N)-.47)*5.5, 0, 1); shore = np.clip(1-inside/16, 0, 1)
        gain = np.maximum(np.maximum(run, shore*.85), np.clip((b-.52)*7, 0, 1))
        w = 1.3+gain*1.7+np.clip((b-.47)*22, 0, 7)+shore*2.5
        h = np.clip(1-gap/w, 0, 1)
        flow = mid(x/24+.0, y/11, 4*f/N)*.6+fine(x/6, y/4.6, z)*.4
        heat = np.where(h > 0, (.10+.62*h**.8+(flow-.5)*.45)*(.16+.84*gain), 0)
        open_ = np.clip((b-.58)*9, 0, 1)                                 # stretches where the crust has melted right through
        heat = np.maximum(heat, open_*(.52+(flow-.5)*1.55)); heat = np.where(heat > .12, heat*1.10, heat)
        img = np.zeros((LH, LW, 4)); t = tone[who % 9000]
        # crust: three dark tones, a lit upper-left edge and a glow bleeding in from the seams
        cr = .9+t*1.3+(fine(x/3, y/2.4, 0)-.5)*1.5+np.where((gap < w+2.2) & (ox+oy < 0), 1.9, 0)-np.where((gap < w+2.2) & (ox+oy > 0), 1.0, 0)
        c = ROCK[np.clip(np.rint(cr+BAYER[yy % 2, xx % 2]*.5), 0, 5).astype(int)]
        warm = (np.clip(1-(gap-w)/8, 0, 1)*gain)[..., None]*.42; c = c*(1-warm)+RAMP[2]*warm
        c = np.where(((h > .25) & (heat <= .12))[..., None], ROCK[0], c)
        img[..., :3] = np.where((heat > .12)[..., None], ramp(np.clip(heat-.06, 0, 1), RAMP, yy, xx), c)
        # shore: broken rock, lit from the lava side
        sh = inside < 0
        rk = 1.2+(fine(x/4, y/3.4, 0)-.5)*4+(edge(x/6, y/5, 0)-.5)*3
        rc = ROCK[np.clip(np.rint(rk), 0, 4).astype(int)]
        gl = np.clip(1+inside/7, 0, 1)[..., None]*(.55+.1*np.sin(2*np.pi*f/N)); rc = rc*(1-gl)+RAMP[3]*gl
        img[..., :3] = np.where(sh[..., None], rc, img[..., :3])
        img[..., :3] = np.where(((inside >= 0) & (inside < 1.7))[..., None], RAMP[7], img[..., :3])
        # the cliff under the court: strata and cracks, lit from below
        cl = (y >= top) & (y < foot); v = np.clip((y-top)/np.maximum(foot-top, 1), 0, 1)
        rib = (x+np.floor(edge(x/3.0, 0*y+1.5, 0)*3)) % 7          # upright basalt, like the walls
        ck = 3.9-v*1.7+(edge(x/9, y/2.6, 0)-.5)*2.0-np.where(rib < 1, 2.4, np.where(rib < 2, -.9, np.where(rib > 5.5, .8, 0)))+(fine(x/3, y/2.4, 0)-.5)*1.4
        cc = ROCK[np.clip(np.rint(ck), 0, 4).astype(int)]; g2 = (np.clip(v-.45, 0, 1)*1.5)[..., None]*(.62+.12*np.sin(2*np.pi*f/N+x/40)[..., None]); cc = cc*(1-g2)+RAMP[4]*g2
        side = np.minimum(x-left, right-x) > -6
        img[..., :3] = np.where((cl & side)[..., None], cc, img[..., :3])
        img[..., :3] = np.where(((y >= top) & (y < top+1.5) & side)[..., None], ROCK[5], img[..., :3])
        far = np.minimum.reduce([x-left, right-x, bot-y])
        img[..., 3] = np.where((y >= top) & (far > -9-wob*.4), 255, 0)
        out.append(img.clip(0, 255).astype("uint8"))
    return out

# ---------------------------------------------------------------- streams: a centre line, a pool or a fall into the lake
SHORE = (4300-8)/2+CLIFF+6      # where the foot of the cliff meets the lake, in baked pixels
STREAMS = [
    {"pts": [(738, 3866), (786, 3888), (838, 3926), (852, 3972), (820, 4012), (806, 4040)], "pool": (802, 4046, 46, 22)},
    {"pts": [(1838, 3828), (1788, 3850), (1734, 3894), (1716, 3944), (1744, 3988), (1756, 4014)], "pool": (1754, 4020, 46, 22)},
    {"pts": [(1838, 4094), (1790, 4112), (1728, 4140), (1694, 4186), (1704, 4236), (1680, 4286), (1678, 4344)], "pool": None},
    {"pts": [(724, 4168), (764, 4186), (806, 4218), (800, 4262), (812, 4300), (812, 4344)], "pool": None},
]
def spline(p, step=.5):
    p = np.array(p, float)/2; q = np.vstack([2*p[0]-p[1], p, 2*p[-1]-p[-2]]); o = []
    for i in range(1, len(q)-2):
        t = np.linspace(0, 1, 40, endpoint=False)[:, None]; a, b, c, d = q[i-1:i+3]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t**2+(3*b-a-3*c+d)*t**3))
    return np.vstack(o+[p[-1:]])
def stream(s, seed):
    c = spline(s["pts"]); L = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; pad = 26
    lo = c.min(0); hi = c.max(0)
    if s["pool"]: a = np.array(s["pool"], float)/2; lo = np.minimum(lo, a[:2]-a[2:]); hi = np.maximum(hi, a[:2]+a[2:])
    x0, y0 = np.floor(lo-pad).astype(int); x1, y1 = np.ceil(hi+pad).astype(int)
    yy, xx = np.mgrid[y0:y1, x0:x1]; x, y = xx+.5, yy+.5
    D = np.hypot(x[..., None]-c[:, 0], (y[..., None]-c[:, 1])); k = D.argmin(-1); d = np.take_along_axis(D, k[..., None], -1)[..., 0]; al = L[k]
    e = Noise(64, 64, 1, seed); rag = (e(x/6, y/6, 0)-.5)*5+(e(x/2.4+7, y/2.4, 0)-.5)*2.6
    half = 6.6+2.6*np.sin(al/13+seed)+1.6*np.clip(1-al/14, 0, 1)*2
    fall = np.clip((y-SHORE+9)/9, 0, 1) if not s["pool"] else 0      # a stream that reaches the lake fans out as it pours in
    ins = half+fall*5-d+rag*.7; ins0 = ins
    if s["pool"]:
        px, py, rx, ry = a; r = np.hypot((x-px)/rx, (y-py)/ry); pin = (1-r)*min(rx, ry)*1.15+rag*.8
        ins = np.where((ins > -6) & (pin > -6), np.maximum(ins, pin)+np.clip(3-abs(ins-pin), 0, 3)*.5, np.maximum(ins, pin)); inpool = np.clip(pin/4, 0, 1)
    else: inpool = np.zeros_like(d)
    tg = np.gradient(c, axis=0)[k]; side = np.where(tg[..., 0]*(y-c[k, 1])-tg[..., 1]*(x-c[k, 0]) > 0, 1, -1)*d
    f1, f2, still, boil, stone = Noise(3, 32, 2, seed+1), Noise(2, 32, 2, seed+2), Noise(64, 64, 1, seed+3), Noise(64, 64, 3, seed+4), Noise(96, 96, 1, seed+5)
    tn = np.random.RandomState(seed+9).rand(997); run = al/7.0      # the kerb's blocks: along the stream, and round the pool
    if s["pool"]: th = np.arctan2((y-py)/ry, (x-px)/rx); rnd = pin > ins0; run = np.where(rnd, 200+th/6.2832*26, run)
    kn = np.floor(run).astype(int)+np.where(side > 0, 300, 0)*(~rnd if s["pool"] else 1); kj = run-np.floor(run)
    gy_, gx_ = np.gradient(ins); lit = -(gx_*.5+gy_*.85)*-1; lit = np.clip(lit, -1, 1)
    out = []
    for f in range(N):
        t = f/N
        a1 = f1(al/11-3*t, side/3.2+16, 2*t); a2 = f2(al/21-2*t, side/5+16, 0)
        fl = a1*.55+a2*.45; bo = boil(x/7, y/5, 3*t)*.6+boil(x/3+20, y/2.4, 3*t)*.4
        fl = fl*(1-inpool)+bo*inpool
        core = np.clip(ins/7.5, 0, 1)
        heat = .40+.34*core+(fl-.5)*1.15
        crust = ((still(x/8, y/6, 0)+(fl-.5)*.9) > .66) & (ins > 1.6)
        img = np.zeros(x.shape+(4,)); img[..., :3] = ramp(np.clip(heat, .28, 1), RAMP, yy, xx); img[..., 3] = 255
        cr = ROCK[np.clip(np.rint(1.6+(stone(x/2.6, y/2.2, 0)-.5)*3), 0, 4).astype(int)]*.75+RAMP[1]*.25
        img[..., :3] = np.where(crust[..., None], cr, img[..., :3])
        img[..., :3] = np.where(((ins >= 0) & (ins < 1.3))[..., None], RAMP[7] if f % 6 < 3 else RAMP[6], img[..., :3])
        # the bank: a kerb of cut basalt, block by block, lit along its inner edge and dark on the side away from the light
        bw = 5.0+(np.floor(stone(kn*1.7, side*0+3.5, 0)*3)-1)*.7; bank = (ins < 0) & (ins > -bw)
        bk = 3.0+(tn[kn % 997]-.5)*1.3+(stone(x/2.2, y/2.0, 0)-.5)*1.6+np.where(ins < -bw+1.2, lit*1.7, 0)+np.where(ins > -1.6, .9, 0)
        bk = np.where(kj < .16, .4, np.where(kj < .30, bk+.8, bk))
        bc = ROCK[np.clip(np.rint(bk+BAYER[yy % 2, xx % 2]*.5), 0, 5).astype(int)]; g = (np.clip(1+ins/3.0, 0, 1)*.78)[..., None]; bc = bc*(1-g)+RAMP[5]*g
        img[..., :3] = np.where(bank[..., None], bc, img[..., :3])
        # heat on the ground round it, in three flat steps
        o = -ins-bw; pulse = .9+.1*np.sin(2*np.pi*t); lvl = np.where(o < 4, 62, np.where(o < 9, 36, np.where(o < 15, 16, 0)))*pulse
        out_ = ins <= -bw
        img[..., :3] = np.where(out_[..., None], (232, 84, 30), img[..., :3]); img[..., 3] = np.where(out_, lvl, 255)
        img[..., 3] = np.where((al < 2.5) & (ins <= 0), 0, img[..., 3])       # it starts inside a stone mouth (tools/bake_cinder.py)
        if not s["pool"]: img[..., 3] = np.where(y > SHORE+rag*.6, 0, img[..., 3])      # and stops at the lake's surface, with no bank round its end
        out.append(img.clip(0, 255).astype("uint8"))
    return (x0*2, y0*2), out

def main():
    lk = lake()[::2]; cols = 2     # the lake moves at half the streams' pace
    sheet = np.zeros((LH*((len(lk)+cols-1)//cols), LW*cols, 4), "uint8")
    for i, im in enumerate(lk): sheet[(i//cols)*LH:(i//cols+1)*LH, (i % cols)*LW:(i % cols+1)*LW] = im
    Image.fromarray(sheet).save(os.path.join(ART, "lava_lake.png"))
    meta = {"n": N, "lake": {"w": LW, "h": LH, "cols": cols}, "streams": []}
    done = [stream(s, 40+i*7) for i, s in enumerate(STREAMS)]
    H = sum(o[0].shape[0] for _, o in done); W = max(o[0].shape[1] for _, o in done)
    sh = np.zeros((H, W*N, 4), "uint8"); y = 0
    for (at, o), s in zip(done, STREAMS):
        h, w = o[0].shape[:2]
        for i, im in enumerate(o): sh[y:y+h, i*w:(i+1)*w] = im
        pts = spline(s["pts"])*2; L = np.r_[0, np.cumsum(np.hypot(*np.diff(pts, axis=0).T))]
        solid = [[round(float(np.interp(q, L, pts[:, 0]))), round(float(np.interp(q, L, pts[:, 1])))] for q in np.arange(0, L[-1], 18)]
        meta["streams"].append({"at": [int(at[0]), int(at[1])], "y": y, "w": w, "h": h, "solid": solid, "pool": list(s["pool"]) if s["pool"] else []}); y += h
    Image.fromarray(sh).save(os.path.join(ART, "lava_streams.png")); json.dump(meta, open(os.path.join(ART, "lava.json"), "w"), separators=(",", ":"))
    print("lake", sheet.shape, "streams", sh.shape, os.path.getsize(os.path.join(ART, "lava_lake.png"))//1024, "KB", os.path.getsize(os.path.join(ART, "lava_streams.png"))//1024, "KB")
if __name__ == "__main__": main()
