"""Coordinate migration for the v0.56 farm resize.
warp(x, y): the farm grows east and south.
  - everything at y >= YC moves down DY (the band, the village, Brookside, the Cinder Stair, the harbour)
  - everything at x >= XC above YC moves east DX (the farm's east forest, the temple wall, the Lost Temple)
Rewrites Vector2(x, y) and Rect2(x, y, w, h) number literals in place; prints every change as a log.
Rects that straddle a cut by less than SLACK px move whole (by their top-left); bigger ones stretch.
usage: warp.py [--dry] files...
"""
import re, sys
XC, YC, DX, DY = 1880.0, 1265.0, 928.0, 544.0
SLACK = 80.0
VEC = re.compile(r"(Vector2i?|Rect2i?)\(\s*(-?[0-9]+(?:\.[0-9]+)?)\s*,\s*(-?[0-9]+(?:\.[0-9]+)?)\s*(?:,\s*(-?[0-9]+(?:\.[0-9]+)?)\s*,\s*(-?[0-9]+(?:\.[0-9]+)?)\s*)?\)")

def wx(x, y): return x + DX if (x >= XC and y < YC) else x
def wy(x, y): return y + DY if y >= YC else y

def fmt(orig, v):
    if "." in orig:
        dec = len(orig.split(".")[1])
        return f"{v:.{dec}f}"
    return str(int(round(v)))

def rew(m):
    kind, xs, ys, ws, hs = m.group(1), m.group(2), m.group(3), m.group(4), m.group(5)
    x, y = float(xs), float(ys)
    if ws is None:
        nx, ny = wx(x, y), wy(x, y)
        if (nx, ny) == (x, y): return m.group(0)
        return f"{kind}({fmt(xs, nx)}, {fmt(ys, ny)})"
    w, h = float(ws), float(hs)
    # decide per axis: move whole, or stretch
    ex, ey = x + w, y + h
    # y axis
    if y < YC < ey and (ey - YC) > SLACK and (YC - y) > SLACK: ny, ney = y, ey + DY          # stretch
    elif y < YC < ey: ny, ney = (y, ey) if (ey - YC) <= SLACK else (y + DY, ey + DY)
    elif y >= YC: ny, ney = y + DY, ey + DY
    else: ny, ney = y, ey
    # x axis (only above the y cut, judged on the rect's top)
    above = y < YC
    if not above: nx, nex = x, ex
    elif x < XC < ex and (ex - XC) > SLACK and (XC - x) > SLACK: nx, nex = x, ex + DX
    elif x < XC < ex: nx, nex = (x, ex) if (ex - XC) <= SLACK else (x + DX, ex + DX)
    elif x >= XC: nx, nex = x + DX, ex + DX
    else: nx, nex = x, ex
    if (nx, ny, nex - nx, ney - ny) == (x, y, w, h): return m.group(0)
    return f"{kind}({fmt(xs, nx)}, {fmt(ys, ny)}, {fmt(ws, nex - nx)}, {fmt(hs, ney - ny)})"

dry = "--dry" in sys.argv
for f in [a for a in sys.argv[1:] if not a.startswith("--")]:
    lines = open(f).read().split("\n")
    fn = "<top>"; n = 0
    for i, ln in enumerate(lines):
        if ln.startswith("func "): fn = ln.split("(")[0][5:]
        else:
            m0 = re.match(r"^(const|var) (\w+)", ln)
            if m0: fn = "<" + m0.group(2) + ">"
        if "#" in ln:
            # leave comments alone
            code, sep, com = ln.partition("#")
            # a '#' inside a string: be conservative and only rewrite the code part
        else:
            code, sep, com = ln, "", ""
        new = VEC.sub(rew, code)
        if new != code:
            for a, b in zip(VEC.findall(code), VEC.findall(new)):
                pass
            olds = [m.group(0) for m in VEC.finditer(code)]
            news = [m.group(0) for m in VEC.finditer(new)]
            for a, b in zip(olds, news):
                if a != b: print(f"{f}:{i+1}:{fn}: {a} -> {b}"); n += 1
            lines[i] = new + sep + com
    if not dry: open(f, "w").write("\n".join(lines))
    print(f"## {f}: {n} literals moved", file=sys.stderr)
