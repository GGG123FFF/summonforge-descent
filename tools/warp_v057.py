"""v0.57 coordinate migration: the village grows to 100x52 tiles, Brookside to 48x44.
Regions (v0.56 coords):
  N: y < 1904 (farm, temple, band)            unchanged
  S: y >= 2840 (town wall and below)          y + 736; x + 992 if x >= 2240 (harbour/quay)
  E: x >= 2290, 1904 <= y < 2840 (river, Brookside)
        y' = 1904 + (y-1904)*SY ; x' = x+992 (river corridor, x<2470) or 3462+(x-2470)*1.536 (Brookside)
  V: x < 2290, 1904 <= y < 2840 (village)
        x' = 76 + (x-76)*SXV ; y' = 1904 + (y-1904)*SY      (a first spread; key buildings are then placed by hand)
Rects smaller than 400px both ways move whole (by their centre); bigger ones warp corner by corner.
usage: warp2.py [--dry] files..."""
import re, sys
SY = (3576.0 - 1904.0) / (2840.0 - 1904.0)
SXE = (3275.0 - 1180.0) / (2290.0 - 1180.0)
VEC = re.compile(r"(Vector2i?|Rect2i?)\(\s*(-?[0-9]+(?:\.[0-9]+)?)\s*,\s*(-?[0-9]+(?:\.[0-9]+)?)\s*(?:,\s*(-?[0-9]+(?:\.[0-9]+)?)\s*,\s*(-?[0-9]+(?:\.[0-9]+)?)\s*)?\)")

def warp(x, y):
    if y < 1904.0: return x, y
    if y >= 2840.0: return (x + 992.0 if x >= 2240.0 else x), y + 736.0
    ny = 1904.0 + (y - 1904.0) * SY
    if x >= 2290.0:
        nx = x + 992.0 if x < 2470.0 else 3462.0 + (x - 2470.0) * 1.536
        return nx, ny
    # the village keeps its spine (the farm gate road, x 1180) and its west half; the east half doubles
    nx = x if x < 1180.0 else 1180.0 + (x - 1180.0) * SXE
    return nx, ny

def fmt(orig, v):
    if "." in orig: return f"{v:.{len(orig.split('.')[1])}f}"
    return str(int(round(v)))

def rew(m):
    kind, xs, ys, ws, hs = m.group(1), m.group(2), m.group(3), m.group(4), m.group(5)
    x, y = float(xs), float(ys)
    if ws is None:
        nx, ny = warp(x, y)
        if abs(nx - x) < 0.01 and abs(ny - y) < 0.01: return m.group(0)
        return f"{kind}({fmt(xs, nx)}, {fmt(ys, ny)})"
    w, h = float(ws), float(hs)
    if w < 400.0 and h < 400.0:
        cx, cy = warp(x + w / 2.0, y + h / 2.0)
        nx, ny, nw, nh = cx - w / 2.0, cy - h / 2.0, w, h
    else:
        nx, ny = warp(x, y); ex, ey = warp(x + w, y + h)
        nw, nh = ex - nx, ey - ny
    if max(abs(nx - x), abs(ny - y), abs(nw - w), abs(nh - h)) < 0.01: return m.group(0)
    return f"{kind}({fmt(xs, nx)}, {fmt(ys, ny)}, {fmt(ws, nw)}, {fmt(hs, nh)})"

dry = "--dry" in sys.argv
for f in [a for a in sys.argv[1:] if not a.startswith("--")]:
    lines = open(f).read().split("\n")
    fn = "<top>"; n = 0
    for i, ln in enumerate(lines):
        if ln.startswith("func "): fn = ln.split("(")[0][5:]
        else:
            m0 = re.match(r"^(const|var) (\w+)", ln)
            if m0: fn = "<" + m0.group(2) + ">"
        code, sep, com = (ln.partition("#") if "#" in ln else (ln, "", ""))
        new = VEC.sub(rew, code)
        if new != code:
            for a, b in zip([m.group(0) for m in VEC.finditer(code)], [m.group(0) for m in VEC.finditer(new)]):
                if a != b: print(f"{f}:{i+1}:{fn}: {a} -> {b}"); n += 1
            lines[i] = new + sep + com
    if not dry: open(f, "w").write("\n".join(lines))
    print(f"## {f}: {n} literals moved", file=sys.stderr)
