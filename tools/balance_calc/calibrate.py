#!/usr/bin/env python3
"""Reproduce historical comparisons without launching the engine or bots."""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from statistics import median

import defence as D
import model as M
from run_calc import write_json

RESEARCH = M.ROOT / "docs" / "research"


def comparison(source, case, measured, estimate):
    return {"source": source, "case": case, "measured": measured, "estimate": estimate,
            "signed_error_pct": (estimate / measured - 1) * 100 if measured else None}


def archive_vnext():
    """Archived deterministic game measurements. Fit crowd on Fire only."""
    source = "vnext_balance/BALANCE_SIMS.md"
    labels = ("armored", "control_resist", "crowd25", "fast", "healers",
              "single_boss", "ten", "three", "wave_m1_w6", "wave_m3_w12")
    cases = {"crowd25": (25, 0.10, 1.0, 0.0), "ten": (10, 0.10, 1.0, 0.0),
             "single_boss": (1, 0.25, 0.72, 0.30)}
    rows = []
    tier_a = (RESEARCH / source).read_text(encoding="utf-8").split("## Tier B", 1)[0]
    for line in tier_a.splitlines():
        columns = [col.strip() for col in line.strip("|").split("|")]
        if not re.fullmatch(r"`(fire|ice|electric|poison|stone|meteor|volcano)3`", columns[0]):
            continue
        recipe = columns[0].strip("`")
        for case, (count, armor, speed, resist) in cases.items():
            measured = float(columns[2 + labels.index(case)])
            sample = D.reference_case(recipe, count, 0.4, armor=armor, speed=speed, control_resist=resist)
            # The historical lab used a bodyless sharpshooter (no default class
            # power/APS). Include its two extra engagement tiles in the denominator.
            hit_rate = M.PACE["attack_speed"] * M.PACE["hit_damage"]
            dps = sample["dps"] * (1 + sample["fractions"]["direct"] * (hit_rate - 1))
            dps *= sample["window_s"] / (sample["window_s"] + 2 / speed)
            rows.append(comparison(source, f"{recipe}/{case}", measured, dps))
    train = next(row for row in rows if row["case"] == "fire3/crowd25")
    factor = train["measured"] / train["estimate"]
    for row in rows:
        row["fit_on_this_row"] = row is train
        row["fitted_estimate"] = row["estimate"] * factor
        row["fitted_error_pct"] = (row["fitted_estimate"] / row["measured"] - 1) * 100
    holdout = [row for row in rows if not row["fit_on_this_row"]]
    return {"trial_factor": factor, "holdout_n": len(holdout),
            "holdout_median_absolute_error_pct": median(abs(r["signed_error_pct"]) for r in holdout),
            "holdout_trial_median_absolute_error_pct": median(abs(r["fitted_error_pct"]) for r in holdout),
            "applied_to_run_v3": False, "rows": rows}


def archive_bodies():
    """Compare grade scaling ratios with historical six-scenario averages."""
    source = "vn3_balance/BODIES.md"
    measured = {"sentinel": (45.6, 55.3, 63.7), "hunter": (47.8, 58.4, 69.1),
                "ricochet": (59.4, 92.1, 125.2)}
    sample = D.measure_recipe("fire3")["crowd"]
    rows = []
    for body, dps in measured.items():
        base = D.runtime_dps(sample, body, 1, "fire")
        for grade, observed in zip((3, 5), dps[1:]):
            ratio = D.runtime_dps(sample, body, grade, "fire") / base
            rows.append(comparison(source, f"{body}/G{grade}:G1", observed / dps[0], ratio))
    return rows


def archive_grafts():
    """Run the same no-kill Python harness on five representative archived recipes."""
    source = "army_balance/graft_measure.json"
    archive = json.loads((RESEARCH / source).read_text(encoding="utf-8"))
    reference = M.REF["wave"]
    rows = []
    for group in ("picked_171", "fixture", "save_legacy", "save_selected", "depth_width"):
        row = next(r for r in archive["groups"][group]["baseline"] if "error" not in r)
        sample = D.reference_case(row["recipe"], 8, reference["spacing_tiles"],
                                  armor=reference["armor_pct"], seconds=14)
        rows.append(comparison(source, group, row["dps"], sample["dps"]))
    return rows


def historical_scope():
    """Comparisons with mismatched modes, explicitly excluded from coefficient fit."""
    classic = json.loads((RESEARCH / "balance_v1/runtime.json").read_text(encoding="utf-8"))["waves"][0]
    first = M.wave_demand(1, 1)
    rows = [comparison("balance_v1/runtime.json", "M1W1 troop count", classic["count"], first["count"]),
            comparison("balance_v1/runtime.json", "M1W1 normal HP", classic["hp"]["normal"], first["hp_base"]),
            comparison("balance_v1/runtime.json", "M1W1 spacing", classic["spawn_spacing"][0], first["spawn_gap_s"])]
    # Stage G measured a previous three-road director with its own wallets.
    rows.append(comparison("gameplay_v2/reports/STAGE_G_SIMS_NEON.md", "W1 mean mana earned",
                           176.2, first["income"]["kill_mana"] + first["income"]["wave_clear_mana"]))
    rows.append(comparison("gameplay_v2/reports/STAGE_G_SIMS_NEON.md", "W1 mean stones earned",
                           5.0, first["income"]["kill_stones"]))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=M.ROOT / "tests/artifacts/balance_calc/calibration.json")
    args = parser.parse_args()
    if not args.out.resolve().is_relative_to(M.ROOT):
        parser.error("--out proje içinde olmalı")
    write_json(args.out, {"historical_game_trial": archive_vnext(), "body_grades": archive_bodies(),
                          "grafts": archive_grafts(), "mode_comparisons_unfitted": historical_scope()})
    print(args.out.relative_to(M.ROOT) if args.out.is_absolute() else args.out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
