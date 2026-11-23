#!/usr/bin/env python3
"""Compare two balance_sims.gd JSON runs build by build (real DPS per scenario, and DPS per 100 mana).
    python3 tools/vnext/balance_diff.py OLD.json NEW.json [scenario ...]"""
import json, sys

old, new = (json.load(open(p)) for p in sys.argv[1:3])
scen = sys.argv[3:] or ["single_boss", "three", "crowd25", "wave_m3_w12"]
idx = lambda d: {(r["build"], r["scenario"]): r for r in d["rows"] if not str(r["build"]).startswith("economy")}
o, n = idx(old), idx(new)
builds = list(dict.fromkeys(b for b, _ in n))
print(f"{'build':26} {'tier':5} {'mana':>5} " + " ".join(f"{s[:11]:>17}" for s in scen))
for b in builds:
    any_r = next(r for (bb, _), r in n.items() if bb == b)
    cells = []
    for s in scen:
        a, c = o.get((b, s)), n.get((b, s))
        cells.append(f"{a['real_dps'] if a else 0:7.1f}→{c['real_dps'] if c else 0:7.1f}" + ("  " if True else ""))
    print(f"{b:26} {str(any_r['tier'])[:5]:5} {any_r['cost']:>5} " + " ".join(f"{x:>17}" for x in cells))
