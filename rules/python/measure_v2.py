"""Rune Mechanics v2 measurement: the same recipes under the old (v1) and new (v2) graft model.

    python3 measure_v2.py                 # both models -> reports/mechanics_v2_measure.{md,json}
    python3 measure_v2.py --model v1      # one model, JSON to stdout

Width:  1, 2, 4, 8, 16, 32, 64 donors on ONE ability.
Depth:  1..8 nested donors (each donor grafted into the previous donor's ability).
Enemies have huge HP so kills never cap the measurement (death effects: contagion 24 × 40 HP, frozen-death shards 3 towers, 24 × 90 HP);
one tower; reference 1-D path (sim.py).
"""
from __future__ import annotations

import copy
import json
import sys
from pathlib import Path

import resolver
import sim

HERE = Path(__file__).resolve().parent
WIDTHS = [1, 2, 4, 8, 16, 32, 64]
DEPTHS = [1, 2, 3, 4, 5, 6, 8]

WIDTH_CASES = {
    "W-damage":   ("fire3", "fire_hit", "fire1"),
    "W-mana":     ("fire3", "fire_hit", "mana3"),
    "W-dot":      ("fire3", "fire_hit", "poison3"),
    "W-chain":    ("fire3", "fire_hit", "electric3"),
    "W-slow":     ("fire3", "fire_hit", "ice2"),
    "W-burntick": ("fire3", "burn", "electric1"),
    "W-push":     ("fire3", "fire_hit", "water3"),
}

DEATH = {"D-contagion", "D-shards"}      # death effects need kills: low-HP waves
# (root, root ability, donor rune, donor ability used for the next level, leaf)
DEPTH_CASES = {
    "D-damage":    ("fire1", "fire_hit", "fire1", "fire_hit", None),
    "D-chain":     ("fire3", "fire_hit", "electric3", "chain", "ice2"),
    "D-pierce":    ("light3", "pierce", "electric3", "chain", "ice2"),
    "D-fragments": ("stone3", "fragments", "electric3", "chain", "ice2"),
    "D-burnchain": ("fire3", "burn", "electric3", "chain", "poison1"),
    "D-contagion": ("poison4", "contagion", "poison4", "contagion", None),
    "D-shards":    ("fire3", "fire_hit", "ice5", "ice_shards", None),
    "D-mana":      ("fire3", "fire_hit", "electric3", "chain", "mana3"),
}


def width_recipe(root, ability, donor, n):
    return f"{root}{{{ability}:[{','.join([donor] * n)}]}}"


def depth_recipe(root, ability, donor, dab, leaf, d):
    inner = leaf or donor
    for _ in range(d - 1):
        inner = f"{donor}{{{dab}:[{inner}]}}"
    return f"{root}{{{ability}:[{inner}]}}"


def run(recipe, seconds=14.0, count=8, hp=1e7, towers=1):
    xs = [6.0 - (towers - 1) * 0.5 + i for i in range(towers)]
    w = sim.World([recipe] * towers, hp=hp, count=count, seconds=seconds, tower_xs=xs)
    s = w.run()
    d = w.diag if hasattr(w, "diag") else {}
    attacks = max(1, round(seconds / sim.SPEC["runes"][resolver.parse(recipe).rune].get("attack_s", sim.REF["attack_period_s"])))
    return {
        "dps": round(s["damage"] / w.t, 2),
        "applications": s["applications"],
        "rejected_budget": s["rejected_events"],
        "max_gen": s["max_gen"],
        "hops": sum(s["hops"].values()),
        "statuses": {k: v for k, v in sorted(s["statuses"].items())},
        "frozen": s["frozen"], "shards": s["shards"], "contagion": s["contagion"],
        "mana": round(s["mana"], 1),
        "mana_raw_per_hit": round(d.get("mana_raw", 0.0) / attacks, 2),
        "prop_run": {str(k): v for k, v in sorted(d.get("prop_run", {}).items())},
        "prop_targets": {str(k): v for k, v in sorted(d.get("prop_targets", {}).items())},
        "prop_blocked_gen": {str(k): v for k, v in sorted(d.get("prop_blocked_gen", {}).items())},
        "prop_blocked_budget": {str(k): v for k, v in sorted(d.get("prop_blocked_budget", {}).items())},
    }


def measure(model: str) -> dict:
    saved = copy.deepcopy(resolver.SPEC["coefficients"])
    if "model" in resolver.SPEC["coefficients"]:
        resolver.SPEC["coefficients"]["model"] = model
    out = {"model": model, "width": {}, "depth": {}}
    try:
        for name, (root, ab, donor) in WIDTH_CASES.items():
            out["width"][name] = {n: run(width_recipe(root, ab, donor, n)) for n in WIDTHS}
            out["width"][name]["recipe"] = width_recipe(root, ab, donor, 2)
        for name, (root, ab, donor, dab, leaf) in DEPTH_CASES.items():
            hp, count, tw = {"D-contagion": (40, 24, 1), "D-shards": (90, 24, 3)}.get(name, (1e7, 8, 1))
            out["depth"][name] = {d: run(depth_recipe(root, ab, donor, dab, leaf, d), hp=hp, count=count, towers=tw) for d in DEPTHS}
            out["depth"][name]["recipe"] = depth_recipe(root, ab, donor, dab, leaf, 2)
    finally:
        resolver.SPEC["coefficients"].clear()
        resolver.SPEC["coefficients"].update(saved)
    return out


def _cell(r, key):
    return r[key] if not isinstance(r[key], dict) else (sum(r[key].values()) if r[key] else 0)


def table(res_by_model: dict, kind: str, keys) -> list[str]:
    lines = []
    models = list(res_by_model)
    xs = WIDTHS if kind == "width" else DEPTHS
    for name in res_by_model[models[0]][kind]:
        rec = res_by_model[models[0]][kind][name]["recipe"]
        lines += [f"#### {name} — `{rec}` ({'n donors' if kind == 'width' else 'depth d'})", ""]
        lines.append("| metric | model | " + " | ".join(str(x) for x in xs) + " |")
        lines.append("|---|---|" + "---|" * len(xs))
        for key in keys:
            for m in models:
                rows = res_by_model[m][kind][name]
                lines.append(f"| {key} | {m} | " + " | ".join(str(_cell(rows[x], key)) for x in xs) + " |")
        lines.append("")
    return lines


def main():
    args = sys.argv[1:]
    if "--model" in args:
        print(json.dumps(measure(args[args.index("--model") + 1]), indent=1))
        return
    models = ["v1", "v2"] if "model" in resolver.SPEC["coefficients"] else ["v1"]
    res = {m: measure(m) for m in models}
    (HERE.parents[1] / "docs" / "reports").mkdir(exist_ok=True)
    (HERE.parents[1] / "docs" / "reports" / "mechanics_v2_measure.json").write_text(json.dumps(res, indent=1))
    keys_w = ["dps", "mana_raw_per_hit", "applications", "rejected_budget", "hops"]
    keys_d = ["dps", "hops", "prop_run", "prop_targets", "prop_blocked_gen", "prop_blocked_budget", "max_gen",
              "frozen", "shards", "contagion", "mana_raw_per_hit"]
    md = ["# Rune Mechanics v2 — old vs new measurement", "",
          "Generated by `rules/python/measure_v2.py` (Python reference, 1-D path, 8 enemies with 10⁷ HP, one tower, 14 s).",
          "`prop_*` columns are summed over all recipe depths; the JSON has them per depth.", "",
          "## Width", ""] + table(res, "width", keys_w) + ["## Depth", ""] + table(res, "depth", keys_d)
    (HERE.parents[1] / "docs" / "reports" / "mechanics_v2_measure.md").write_text("\n".join(md) + "\n")
    print("wrote reports/mechanics_v2_measure.{md,json} for", models)


if __name__ == "__main__":
    main()
