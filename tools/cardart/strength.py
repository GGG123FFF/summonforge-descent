#!/usr/bin/env python3
# How strong each card proved in simulated games, as 1-10, for the deck builders in both versions.
# First: Godot ... res://cards.tscn -- --cardsim=20000 --simseed=1 --simout=/tmp/ct1.json   (and again with another seed)
# Then:  strength.py /tmp/ct1.json /tmp/ct2.json   -> writes tools/cardart/strength.json, which export_cards.py reads
import json, sys, os
here = os.path.dirname(os.path.abspath(__file__))
C = json.load(open(here + '/../../project/art/cards/cards.json'))['cards']
S = {}
for p in sys.argv[1:]:
    for k, v in json.load(open(p))['cards'].items(): S[k] = [a + b for a, b in zip(S.get(k, [0] * 7), v)]
base = {}
for k, v in S.items():
    b = base.setdefault(C[k]['f'], [0, 0]); b[0] += v[2]; b[1] += v[3]
out = {}
for k, v in S.items():
    b = base[C[k]['f']]
    d = 100 * v[3] / max(1, v[2]) - 100 * b[1] / b[0]        # win rate when drawn, against the faction's average
    out[k] = max(1, min(10, round(5 + d * 0.45)))
json.dump(out, open(here + '/strength.json', 'w'), indent=0, sort_keys=True)
print(len(out), 'cards rated', {n: list(out.values()).count(n) for n in range(1, 11)})
