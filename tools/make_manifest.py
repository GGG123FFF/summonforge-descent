#!/usr/bin/env python3
"""Writes update.json at the repo root: every file under project/ with git's fingerprint and its size, for the in-game
updater (project/upd.gd). Run it last thing before a release is committed.
  python3 -I tools/make_manifest.py <repo root>"""
import sys, os, re, json, hashlib, subprocess
R = sys.argv[1]
fs = [f for f in subprocess.check_output(['git', '-C', R, 'ls-files', '-z', '--cached', '--others', '--exclude-standard', 'project']).decode().split('\0') if f and os.path.exists(os.path.join(R, f))]
out = []
for f in sorted(set(fs)):
    b = open(os.path.join(R, f), 'rb').read(); out.append([f[8:], hashlib.sha1(b'blob %d\0' % len(b) + b).hexdigest(), len(b)])
v = re.search(r'const VERSION := "([0-9.]+)"', open(R + '/project/g.gd').read()).group(1)
open(R + '/update.json', 'w').write('{"version":"%s","files":[\n' % v + ',\n'.join(json.dumps(x, separators=(',', ':')) for x in out) + '\n]}\n'); print(v, len(out), 'files')
