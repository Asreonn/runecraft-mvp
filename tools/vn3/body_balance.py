#!/usr/bin/env python3
"""VN3-8 tower-body balance report from a `balance_sims.gd --bodies RECIPE` run (2026-11-20).

    python3 tools/vn3/body_balance.py tests/artifacts/vnext/balance_bodies.json [docs/research/vn3_balance/BODIES.md]

Per body and grade (G1/G3/G5, same rune on every body): mean real DPS over the scenarios, DPS per 100 Mana Stones of the
body's price (scripts/quality.gd price_single = 100 × rarity mult × grade mult), growth vs its own G1, rank by rarity; then
same-type (spam) vs mixed trios. Support bodies (Marker, Resonance) credit other towers, so their own row is low by design
and only the trios show their value.
"""
import json
import statistics as st
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
run = json.load(open(sys.argv[1]))
out = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "docs/research/vn3_balance/BODIES.md"
bodies = json.load(open(ROOT / "data/tower_bodies_v2.json"))["bodies"]
rows = run["rows"]
scen = sorted({r["scenario"] for r in rows})
RAR = ["common", "uncommon", "rare", "epic", "legendary"]

single = defaultdict(dict)      # body -> grade -> row list
for r in rows:
    if r["kind"] == "single":
        b, g = r["bodies"][0]
        single[b].setdefault(int(g), []).append(r)
mean = lambda rs: st.mean(x["real_dps"] for x in rs)
cost = lambda rs: rs[0]["cost"]

lines = ["# VN3-8 — Kule gövdeleri dengesi (20 Kas 2026)", "",
         f"`balance_sims.gd --bodies {run['recipe']}` (belirlenimci sim; her gövdede aynı rün `{run['recipe']}`, tek kule, "
         f"senaryolar: {', '.join(scen)}). `fiyat` = gövdenin Mana Taşı fiyatı (`scripts/quality.gd price_single`). "
         "DPS = gerçek can hasarı / çatışma süresi, senaryo ortalaması.", "",
         "## Gövde × derece", "",
         "| Gövde | nadirlik | mekanik | G1 DPS | G3 DPS | G5 DPS | G5/G1 | fiyat G1/G3/G5 | DPS/100 taş G1 · G3 · G5 |",
         "|---|---|---|---:|---:|---:|---:|---|---|"]
table = []
for b, gs in single.items():
    d = bodies[b]
    vals = {g: mean(rs) for g, rs in gs.items()}
    eff = {g: vals[g] / cost(gs[g]) * 100 for g in gs}
    table.append((RAR.index(d["rarity"]), b, d, vals, eff, {g: cost(rs) for g, rs in gs.items()}))
table.sort(key=lambda t: (t[0], -t[3].get(3, 0)))
for _, b, d, vals, eff, price in table:
    lines.append(f"| {d['tr']} | {d['rarity']} | {d.get('mechanic', '')} | {vals.get(1, 0):.1f} | {vals.get(3, 0):.1f} | "
                 f"{vals.get(5, 0):.1f} | {vals.get(5, 0) / max(vals.get(1, 1e-9), 1e-9):.2f} | "
                 f"{price.get(1)}/{price.get(3)}/{price.get(5)} | {eff.get(1, 0):.1f} · {eff.get(3, 0):.1f} · {eff.get(5, 0):.1f} |")

lines += ["", "## Nadirliğe göre (G3, destek gövdeleri hariç)", "", "| nadirlik | gövde | ort. G3 DPS | ort. DPS/100 taş |", "|---|---:|---:|---:|"]
SUPPORT = {"marker", "resonance"}
by_r = defaultdict(list)
for ri, b, d, vals, eff, price in table:
    if b not in SUPPORT and 3 in vals:
        by_r[d["rarity"]].append((vals[3], eff[3]))
for rar in RAR:
    if by_r[rar]:
        lines.append(f"| {rar} | {len(by_r[rar])} | {st.mean(v for v, _ in by_r[rar]):.1f} | {st.mean(e for _, e in by_r[rar]):.1f} |")

lines += ["", "## Senaryo başına en iyi gövde (G3)", "", "| senaryo | 1. | 2. | 3. |", "|---|---|---|---|"]
for s in scen:
    c = sorted(((r["real_dps"], bodies[r["bodies"][0][0]]["tr"]) for r in rows if r["kind"] == "single" and r["scenario"] == s
                and int(r["bodies"][0][1]) == 3), reverse=True)
    lines.append(f"| {s} | " + " | ".join(f"{n} {v:.1f}" for v, n in c[:3]) + " |")

lines += ["", "## Aynı tür (spam) ve karma üçlüler (G3 × 3)", "", "| üçlü | toplam fiyat | ort. DPS | DPS/100 taş | en iyi senaryo |",
          "|---|---:|---:|---:|---|"]
trios = defaultdict(list)
for r in rows:
    if r["kind"] == "trio":
        trios[r["build"]].append(r)
for name, rs in trios.items():
    best = max(rs, key=lambda r: r["real_dps"])
    lines.append(f"| {name} | {cost(rs)} | {mean(rs):.1f} | {mean(rs) / cost(rs) * 100:.1f} | {best['scenario']} {best['real_dps']:.1f} |")
out.parent.mkdir(parents=True, exist_ok=True)
out.write_text("\n".join(lines) + "\n")
print("\n".join(lines))
