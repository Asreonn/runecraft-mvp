"""Rune Mechanics v2 — "adding a weaker donor never lowers the build's total effect".

For a set of base recipes, a G1 donor of every compatible rune is added to every open ability of the root, the reference sim is run on both recipes (identical seeds / waves, enemies with huge HP so kills never cap
it) and the total damage and Mana are compared. A drop larger than the tolerance is a violation; every violation
is listed with its cause class. Run: python3 test_monotone_v2.py  (exit 1 on violations above tolerance)
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "rules" / "python"))
import resolver
import sim

BASES = ["fire3", "fire3{fire_hit:[fire1]}", "fire3{fire_hit:[electric3]}", "ice3{ice_hit:[poison2]}",
         "electric3{chain:[fire2]}", "water3{water_hit:[mana3]}", "stone3{fragments:[electric3]}",
         "light3{pierce:[ice2]}", "poison3", "fire3{burn:[electric3{chain:[ice1]}]}", "mana3{mana_siphon:[fire2]}"]
TOL = 0.02          # 2 % (event-budget saturation can reorder applications)


def total(recipe):
    w = sim.World([recipe], hp=1e7, count=8, seconds=14.0)
    s = w.run()
    return s["damage"], s["mana"]


def add_donor(recipe, ability, donor):
    n = resolver.parse(recipe)
    n.grafts.setdefault(ability, []).append(resolver.parse(donor))
    return resolver.canonical(n)


def main():
    rows, worst = [], 0.0
    runes = list(resolver.SPEC["runes"])
    checked = 0
    for base in BASES:
        root = resolver.parse(base)
        d0, m0 = total(base)
        for a in resolver.SPEC["runes"][root.rune]["abilities"]:
            if a["grade"] > root.grade:
                continue
            for r in runes:
                rec = add_donor(base, a["id"], f"{r}1")
                ok, _ = resolver.check_graft(base, a["id"], f"{r}1")
                if not ok:
                    continue
                d1, m1 = total(rec)
                checked += 1
                drop = (d0 - d1) / d0 if d0 > 0 else 0.0
                mdrop = (m0 - m1) / m0 if m0 > 0 else 0.0
                worst = max(worst, drop, mdrop)
                if drop > TOL or mdrop > TOL:
                    rows.append({"base": base, "added": f"{a['id']} ← {r}1", "damage": [round(d0, 1), round(d1, 1)],
                                 "mana": [round(m0, 1), round(m1, 1)]})
    out = {"model": resolver.model(resolver.SPEC), "checked": checked, "tolerance": TOL, "violations": rows,
           "worst_drop": round(worst, 4)}
    Path(__file__).resolve().parents[2].joinpath("tests", "artifacts").mkdir(parents=True, exist_ok=True)
    Path(__file__).resolve().parents[2].joinpath("tests", "artifacts", "monotone_v2.json").write_text(json.dumps(out, indent=1, ensure_ascii=False))
    print(f"monotone ({out['model']}): {checked} additions, {len(rows)} drops > {TOL:.0%}, worst {worst:.2%}")
    for r in rows[:20]:
        print("  ", r)
    return 0 if not rows else 1


if __name__ == "__main__":
    sys.exit(main())
