#!/usr/bin/env python3
"""VN2 target check on a balance_sims run (2026-11-18, merged S1+S2+S3 GLM sessions).
    python3 tools/vnext/vn2_targets.py RUN.json [BASE.json]
Per-mana DPS (real_dps / cost * 100) against the tier's native reference (mean of fire/electric/poison at G3 for
tier A, G5 for tier B), the VN2_COMMON.md targets, dominance (balance_report rule: one build wins >70% of scenarios;
best > 2x second per mana), natives unchanged vs BASE, and the economy arms."""
import json, sys
from collections import defaultdict

run = json.load(open(sys.argv[1]))
base = json.load(open(sys.argv[2] if len(sys.argv) > 2 else "tests/artifacts/vnext/balance_vn2base.json"))
rows = [r for r in run["rows"] if not str(r["build"]).startswith("economy:")]
key = lambda r: (r["build"], r["scenario"])
B = {key(r): r for r in base["rows"]}
per = lambda r: r["real_dps"] / r["cost"] * 100 if r["cost"] else 0.0
scen = sorted({r["scenario"] for r in rows})
REF = {"A": ("fire3", "electric3", "poison3"), "B": ("fire5", "electric5", "poison5")}
by = {key(r): r for r in rows}
ref = {}
for t, names in REF.items():
    for s in scen:
        v = [per(by[(n, s)]) for n in names if (n, s) in by]
        ref[(t, s)] = sum(v) / len(v) if v else 0.0

def x(build, s):
    r = by.get((build, s))
    return per(r) / ref[(r["tier"][0], s)] if r and ref[(r["tier"][0], s)] else float("nan")

def old_x(build, s):
    r = B.get((build, s))
    if not r: return float("nan")
    bref = [per(B[(n, s)]) for n in REF[str(r.get("tier", "A"))[0]] if (n, s) in B]
    return per(r) / (sum(bref) / len(bref)) if bref else float("nan")

FOCUS = ["burn+meteor shower", "chain4+frags", "chain+frags", "burn+shower", "deep volcano",
         "burn+contagion", "burn+toxic", "burn stack+rupture", "burn+intensity+contagion", "golem slam chain"]
print("== focus builds: x native ref (base -> merged)")
for b in FOCUS:
    cells = []
    for s in ("crowd25", "wave_m3_w12", "single_boss"):
        cells.append(f"{s[:6]} {old_x(b, s):.2f}->{x(b, s):.2f}")
    print(f"  {b:26s} " + "  ".join(cells))

print("\n== per tier, scenario: top 3 per mana (x ref)")
bad = 0
for t in ("A", "B"):
    wins = defaultdict(int)
    for s in scen:
        c = sorted((r for r in rows if r["tier"][0] == t and r["scenario"] == s), key=per, reverse=True)
        if not c: continue
        wins[max(c, key=lambda r: r["real_dps"])["build"]] += 1
        top = ", ".join(f"{r['build']} {per(r)/ref[(t, s)]:.2f}" for r in c[:3])
        flag = ""
        if len(c) > 1 and per(c[1]) > 0 and per(c[0]) > 2 * per(c[1]):
            flag = "  ** >2x second"; bad += 1
        print(f"  {t} {s:14s} {top}{flag}")
    w = max(wins.values())
    alarm = w > 0.7 * len(scen)
    bad += alarm
    print(f"  tier {t} winners {dict(wins)} -> {'** DOMINANCE ALARM' if alarm else 'ok'} ({w}/{len(scen)})")

nat = [k for k, r in by.items() if "{" not in r["recipe"] and k in B and abs(B[k]["real_dps"] - r["real_dps"]) > 0.05]
print("\nnative rows changed vs base:", len(nat), nat[:6])
eco = {r["build"]: r for r in run["rows"] if str(r["build"]).startswith("economy:")}
for k, r in eco.items():
    print("  ", k, {a: r.get(a) for a in ("kill_mana", "rune_mana", "kills", "leaks", "time") if a in r})
print("PROBLEMS:", bad + len(nat))
