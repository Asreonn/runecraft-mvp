#!/usr/bin/env python3
"""Crafting v3: power and cost of a picked donor ability against the legacy whole-donor graft (user, 2026-11-02:
"only report the new picked crafting's power and cost difference against the old system; fees and 0.72 unchanged").

Deterministic Python reference (rules/python): no-kill reference wave (enemy HP 1e6), one tower, default duration.
For every host slot below and every donor rune / grade: the legacy graft (all open abilities) and each picked
ability. Power = damage per second added over the bare host; control = frozen / slowed / stunned counts.
Cost = rune value + graft fees (resolver.cost). Writes docs/research/crafting_v3/compare.json and REPORT tables.

    python3 tools/crafting_v3_compare.py [--out docs/research/crafting_v3]
"""
import argparse
import json
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "rules" / "python"))
import resolver as R  # noqa: E402
import sim as S  # noqa: E402

HOSTS = [("fire3", "fire_hit"), ("ice4", "freeze"), ("light3", "light_beam"), ("poison3", "poison_tick")]
HP = 1e6


def run(recipe: str) -> dict:
    s = S.simulate([recipe], hp=HP)
    st = s.get("statuses", {})
    return {"dps": float(s["dps"]), "frozen": int(s.get("frozen", 0)), "slow": int(st.get("slow", 0)),
            "stun": int(st.get("stun", 0)), "fields": sum(int(v) for v in s.get("fields", {}).values())}


def open_abilities(rune: str, g: int) -> list:
    return [a["id"] for a in R.SPEC["runes"][rune]["abilities"] if int(a["grade"]) <= g]


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(ROOT / "docs" / "research" / "crafting_v3"))
    args = ap.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    for host, slot in HOSTS:
        base = run(host)
        for rune in R.SPEC["runes"]:
            for g in range(1, 6):
                legacy_rec = "%s{%s:[%s%d]}" % (host, slot, rune, g)
                try:
                    legacy = run(legacy_rec)
                except Exception as e:  # a donor that cannot be grafted here (should not happen: decision 16)
                    rows.append({"host": host, "slot": slot, "donor": "%s%d" % (rune, g), "error": str(e)})
                    continue
                picks = {}
                for ab in open_abilities(rune, g):
                    rec = "%s{%s:[%s%d:%s]}" % (host, slot, rune, g, ab)
                    r = run(rec)
                    r["cost"] = R.cost(rec)["total_mana"]
                    r["gain"] = round(r["dps"] - base["dps"], 3)
                    picks[ab] = r
                lg = round(legacy["dps"] - base["dps"], 3)
                best = max(picks, key=lambda k: picks[k]["gain"])
                rows.append({"host": host, "slot": slot, "donor": "%s%d" % (rune, g), "base_dps": base["dps"],
                             "legacy": dict(legacy, gain=lg, cost=R.cost(legacy_rec)["total_mana"]),
                             "picks": picks, "best_pick": best, "best_gain": picks[best]["gain"],
                             "mean_gain": round(statistics.mean(p["gain"] for p in picks.values()), 3),
                             "n_open": len(picks)})
    # a nested donor: grafts on two abilities -> one branch travels, the other returns to the inventory
    nested = []
    for donor, pick in [("fire3{fire_hit:[poison2],burn:[ice2]}", "burn"), ("ice4{ice_hit:[fire2],freeze:[electric2]}", "freeze")]:
        legacy_rec = "light3{light_beam:[%s]}" % donor
        rune_txt = donor.split("{", 1)
        picked_rec = "light3{light_beam:[%s:%s{%s}]}" % (rune_txt[0], pick, [p for p in rune_txt[1][:-1].split("],") if p.startswith(pick + ":")][0].rstrip("]") + "]")
        nested.append({"legacy": legacy_rec, "picked": picked_rec, "legacy_cost": R.cost(legacy_rec), "picked_cost": R.cost(picked_rec),
                       "legacy_dps": run(legacy_rec)["dps"], "picked_dps": run(picked_rec)["dps"]})
    (out / "compare.json").write_text(json.dumps({"hosts": HOSTS, "hp": HP, "rows": rows, "nested": nested}, indent=1))
    # summary per donor rune (all hosts, all grades)
    lines = ["| Donor | Legacy +DPS (mean) | Best pick +DPS (mean) | Best / legacy | Mean pick / legacy | Open abilities (G5) |",
             "|---|---:|---:|---:|---:|---:|"]
    for rune in R.SPEC["runes"]:
        rr = [r for r in rows if r.get("donor", "").rstrip("12345") == rune and "legacy" in r]
        lg = statistics.mean(r["legacy"]["gain"] for r in rr)
        bp = statistics.mean(r["best_gain"] for r in rr)
        mp = statistics.mean(r["mean_gain"] for r in rr)
        lines.append("| %s | %.2f | %.2f | %s | %s | %d |" % (rune, lg, bp, "%.0f %%" % (100 * bp / lg) if lg > 0.01 else "–",
                     "%.0f %%" % (100 * mp / lg) if lg > 0.01 else "–", len(open_abilities(rune, 5))))
    (out / "compare_table.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))
    print(json.dumps(nested, indent=1))


if __name__ == "__main__":
    main()
