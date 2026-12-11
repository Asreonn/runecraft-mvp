#!/usr/bin/env python3
"""Tower-body acquisition cost calculator (Gameplay V2 progression pass, 2026-12-02).

Mirrors scripts/economy.gd (price_model / price_mult / tower_cost) and scripts/game.gd (body_price,
BODY_RARITY_PRICE, BODY_GRADE_PRICE, tower_body_price_mult) without curses, relics or ST3 modifiers, so the
numbers are the plain Mana Stone price of the roads_v1 castle shelf. Grades are reached by combining two
same-grade bodies (scripts/rune_store.gd combine_armory), so a grade-g body built from shelf purchases costs
2^(g-1) G1 purchases; a merchant can also sell a grade-g body directly at BODY_GRADE_PRICE[g] x the current price
(the counter advances by 1 per body bought either way; combining never advances it).

Usage: python3 tools/tower_econ_calc.py [--json OUT] [--md OUT]
"""
import argparse
import json
import math
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load_constants():
    src = open(os.path.join(ROOT, "scripts/game.gd"), encoding="utf-8").read()
    grade = [float(x) for x in re.search(r"BODY_GRADE_PRICE := \[([^\]]*)\]", src).group(1).split(",")]
    rarity = {k: float(v) for k, v in re.findall(r'"(\w+)": ([0-9.]+)', re.search(r"BODY_RARITY_PRICE := \{([^}]*)\}", src).group(1))}
    eco = json.load(open(os.path.join(ROOT, "data/camps_v2.json"), encoding="utf-8"))["economy"]
    return grade, rarity, eco


def model_from(eco, **over):
    m = {"model": "exp", "base": float(eco.get("tower_cost_base", 4)), "growth": float(eco.get("tower_cost_growth", 1.0)),
         "max_mult": float(eco.get("tower_price_max_mult", 3.0)), "counters": "shared"}
    m.update(eco.get("tower_price", {}) or {})
    m.update(over)
    return m


def price_mult(m, n, role="attacker"):
    split = m.get("counters", "shared") == "split"
    g = float(m.get("supporter_growth", m["growth"])) if role == "supporter" and split else float(m["growth"])
    kind = m.get("model", "exp")
    if kind == "piecewise":
        knee = int(m.get("knee", 0))
        mult = g ** min(n, knee) * float(m.get("growth_after", g)) ** max(0, n - knee)
    elif kind == "linear":
        mult = 1.0 + float(m.get("step", 0.0)) * n
    else:
        mult = g ** n
    base_mult = float(m.get("supporter_base_mult", 1.0)) if role == "supporter" and split else 1.0
    return min(mult, float(m["max_mult"])) * base_mult


def body_price(m, eco, rarity_mult, grade_mult, n, role="attacker"):
    undiscounted = round(m["base"] * price_mult(m, n, role))
    return math.ceil(undiscounted * rarity_mult * grade_mult * float(eco.get("tower_body_price_mult", 1.0)))


def shelf_series(m, eco, grade, count, role="attacker", rarity=1.0):
    """Prices of `count` consecutive G1 purchases starting from an empty counter."""
    return [body_price(m, eco, rarity, grade[0], n, role) for n in range(count)]


def cap_index(m):
    for n in range(200):
        if price_mult(m, n) >= float(m["max_mult"]) - 1e-9:
            return n
    return None


def scenario_cost(m, eco, grade, plan):
    """plan: list of (role, target_grade). Builds every tower from G1 shelf purchases in order; returns stones."""
    total = 0
    counters = {"attacker": 0, "supporter": 0}
    shared = 0
    split = m.get("counters", "shared") == "split"
    for role, g in plan:
        for _ in range(2 ** (g - 1)):
            n = counters[role] if split else shared
            total += body_price(m, eco, 1.0, grade[0], n, role)
            counters[role] += 1
            shared += 1
    return total


CANDIDATES = [
    ("exp 1.10", {"growth": 1.10}),
    ("exp 1.15", {"growth": 1.15}),
    ("exp 1.18", {"growth": 1.18}),
    ("exp 1.20", {"growth": 1.20}),
    ("exp 1.22", {"growth": 1.22}),
    ("exp 1.26 (control)", {"growth": 1.26}),
    ("legacy 1.50 base 8 (pre-roads)", {"growth": 1.50, "base": 8.0, "max_mult": 80.0}),
    ("piecewise 1.26→1.10 knee 4", {"model": "piecewise", "growth": 1.26, "knee": 4, "growth_after": 1.10}),
    ("piecewise 1.20→1.08 knee 6", {"model": "piecewise", "growth": 1.20, "knee": 6, "growth_after": 1.08}),
    ("linear +15%/buy", {"model": "linear", "step": 0.15}),
    ("linear +20%/buy", {"model": "linear", "step": 0.20}),
]

PLANS = {
    "4 fronts x G2 attacker": [("attacker", 2)] * 4,
    "4 fronts x G3 attacker": [("attacker", 3)] * 4,
    "4 G3 attackers + 2 G2 supporters": [("attacker", 3)] * 4 + [("supporter", 2)] * 2,
    "1 G4 + 3 G2 attackers": [("attacker", 4)] + [("attacker", 2)] * 3,
    "1 G5 attacker": [("attacker", 5)],
    "6 G3 attackers + 3 G3 supporters": [("attacker", 3)] * 6 + [("supporter", 3)] * 3,
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--json")
    ap.add_argument("--md")
    a = ap.parse_args()
    grade, rarity, eco = load_constants()
    out = {"grade_mult": grade, "rarity_mult": rarity, "economy": eco, "candidates": {}}
    lines = ["| model | 1st..8th G1 price | Σ8 | Σ16 | cap at buy # | G2 | G3 | G4 | G5 (from shelf, fresh counter) |",
             "|---|---|---|---|---|---|---|---|---|"]
    plan_rows = ["| model | " + " | ".join(PLANS) + " |", "|---|" + "---|" * len(PLANS)]
    split_rows = ["| model | 4 G3 att + 2 G2 sup shared | split (sup same growth) | split, sup growth 1.10 |", "|---|---|---|---|"]
    for name, over in CANDIDATES:
        m = model_from(eco, **over)
        s16 = shelf_series(m, eco, grade, 16)
        cum = [sum(s16[: 2 ** (g - 1)]) for g in range(1, 6) if 2 ** (g - 1) <= 16]
        row = {"model": m, "g1_prices": s16, "sum8": sum(s16[:8]), "sum16": sum(s16), "cap_index": cap_index(m),
               "grade_from_shelf": cum, "plans": {k: scenario_cost(m, eco, grade, v) for k, v in PLANS.items()}}
        ms = dict(m, counters="split")
        ms2 = dict(m, counters="split", supporter_growth=1.10)
        p = PLANS["4 G3 attackers + 2 G2 supporters"]
        row["split"] = {"shared": scenario_cost(m, eco, grade, p), "split": scenario_cost(ms, eco, grade, p),
                        "split_sup_1.10": scenario_cost(ms2, eco, grade, p)}
        out["candidates"][name] = row
        lines.append(f"| {name} | {', '.join(map(str, s16[:8]))} | {row['sum8']} | {row['sum16']} | {row['cap_index']} | "
                     + " | ".join(str(c) for c in cum[1:]) + " |")
        plan_rows.append(f"| {name} | " + " | ".join(str(row['plans'][k]) for k in PLANS) + " |")
        split_rows.append(f"| {name} | {row['split']['shared']} | {row['split']['split']} | {row['split']['split_sup_1.10']} |")
    direct = ["| grade | price mult vs current G1 | binary G1 equivalents |", "|---|---|---|"]
    for g in range(1, 6):
        direct.append(f"| G{g} | {grade[g-1]} | {2 ** (g-1)} |")
    md = "\n".join(["### Shelf prices and grade cost (common body, no curses/relics)", *lines, "",
                    "### Plans (stones, all bodies bought from the shelf in order)", *plan_rows, "",
                    "### Attacker/supporter counters", *split_rows, "",
                    "### Direct higher-grade purchase (merchant / royal) vs binary combination", *direct])
    print(md)
    if a.json:
        json.dump(out, open(a.json, "w"), indent=1)
    if a.md:
        open(a.md, "w").write(md + "\n")


if __name__ == "__main__":
    main()
