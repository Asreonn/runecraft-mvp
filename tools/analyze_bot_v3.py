#!/usr/bin/env python3
"""Build the bot v3 five-profile comparison from schema-2 persona receipts.

This is an offline analyzer: it never runs Godot or edits source run files.
Expected inputs are in the task's sibling runs/ directory.
"""
from __future__ import annotations

import argparse
import csv
import json
import hashlib
import math
import re
import statistics
import sys
from collections import Counter
from pathlib import Path

SEEDS = (3, 17, 42)
PERSONAS = ("simple", "builder", "greedy", "novice", "crafter_v2")
LEGACY = ("simple", "builder", "greedy", "novice")
EPS = 1e-5


def number(value, label):
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value):
        raise ValueError(f"{label}: expected finite number, got {value!r}")
    return float(value)


def as_counter_dict(value):
    if not isinstance(value, dict):
        raise ValueError("expected counter dictionary")
    return {str(k): number(v, f"counter {k}") for k, v in value.items()}


def parse_result(path: Path, persona: str, seed: int, runs: Path):
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict) or data.get("schema") != 2:
        raise ValueError(f"{path.name}: expected persona schema 2")
    if data.get("persona") != persona or int(data.get("seed", -1)) != seed:
        raise ValueError(f"{path.name}: filename/persona/seed mismatch")
    waves = data.get("waves")
    if not isinstance(waves, list) or not waves:
        raise ValueError(f"{path.name}: missing waves")
    required = {"wave", "hp", "hp_lost", "real_damage", "duration", "kills", "leaks", "damage_by_tower", "combat_stats", "setup"}
    for row in waves:
        if not isinstance(row, dict) or not required <= row.keys():
            raise ValueError(f"{path.name}: wave missing {sorted(required - row.keys()) if isinstance(row, dict) else 'row object'}")
        for key in ("hp_lost", "real_damage", "duration", "kills", "leaks"):
            number(row[key], f"{path.name} W{row.get('wave')} {key}")
        if number(row["duration"], "duration") <= 0:
            raise ValueError(f"{path.name} W{row['wave']}: nonpositive duration")
        damage = number(row["real_damage"], "real_damage")
        attributed = sum(as_counter_dict(row["damage_by_tower"]).values())
        shield = number(row.get("real_shield_damage", 0.0), "real_shield_damage")
        if "real_shield_damage" in row and abs(shield - number(row["combat_stats"].get("real.shield", 0.0), "real.shield")) > EPS:
            raise ValueError(f"{path.name} W{row['wave']}: shield damage does not match the combat counter")
        residual = damage + shield - attributed
        recorded = number(row.get("tower_damage_residual", residual), "tower_damage_residual")
        if abs(residual) > EPS or abs(recorded - residual) > EPS:
            raise ValueError(f"{path.name} W{row['wave']}: damage attribution residual {residual:.12g}")
        if not isinstance(row["setup"], list):
            raise ValueError(f"{path.name} W{row['wave']}: setup must be a list")

    purchases = data.get("purchases")
    if not isinstance(purchases, list):
        raise ValueError(f"{path.name}: purchases list missing")
    split = {}
    for action in purchases:
        if not isinstance(action, dict) or "kind" not in action:
            raise ValueError(f"{path.name}: malformed purchase")
        kind = str(action["kind"])
        entry = split.setdefault(kind, {"count": 0, "mana": 0.0, "stones": 0.0})
        entry["count"] += 1
        entry["mana"] += number(action.get("mana"), f"purchase {kind}.mana")
        entry["stones"] += number(action.get("stones"), f"purchase {kind}.stones")
    spent = number(data.get("spent"), "spent")
    stones_spent = number(data.get("stones_spent"), "stones_spent")
    if abs(sum(v["mana"] for v in split.values()) - spent) > EPS:
        raise ValueError(f"{path.name}: purchase mana sum does not match spent")
    if abs(sum(v["stones"] for v in split.values()) - stones_spent) > EPS:
        raise ValueError(f"{path.name}: purchase stone sum does not match stones_spent")

    total_damage = sum(number(w["real_damage"], "real_damage") for w in waves)
    duration = sum(number(w["duration"], "duration") for w in waves)
    totals = {key: sum(number(w[key], key) for w in waves) for key in ("hp_lost", "kills", "leaks")}
    income_mana = sum(number(w.get("gross_mana"), "gross_mana") for w in waves)
    stones_gained = sum(number(w.get("stones_gained"), "stones_gained") for w in waves)
    final_setup = waves[-1]["setup"]
    classes = Counter(str(t.get("class", "?")) for t in final_setup)
    final_depths = [number(t.get("depth"), "final tower depth") for t in final_setup]
    all_depths = [number(t.get("depth"), "wave tower depth") for row in waves for t in row["setup"]]
    equipped = []
    for tower in final_setup:
        for slot, passive in enumerate(tower.get("passives", [])):
            if passive is not None:
                if not isinstance(passive, dict) or not {"passive", "tier"} <= passive.keys():
                    raise ValueError(f"{path.name}: malformed equipped passive")
                equipped.append({"passive": str(passive["passive"]), "tier": int(passive["tier"]),
                                 "tower_id": tower.get("id"), "tower_class": tower.get("class"), "slot": slot})
    combat = Counter()
    for w in waves:
        combat.update(as_counter_dict(w["combat_stats"]))
    status = {k: v for k, v in sorted(combat.items()) if k.startswith("status.")}
    proc_path = runs / (path.stem + ".process.json")
    if not proc_path.is_file():
        raise ValueError(f"{path.name}: process receipt missing")
    proc = json.loads(proc_path.read_text(encoding="utf-8"))
    if proc.get("valid_result") is not True or proc.get("returncode") != 0:
        raise ValueError(f"{proc_path.name}: process receipt is not valid_result with returncode 0")
    receipt_result = proc.get("result", {})
    for key in ("persona", "seed", "completed", "hp", "spent"):
        if receipt_result.get(key) != data.get(key):
            raise ValueError(f"{proc_path.name}: receipt {key} disagrees with raw result")
    policy_rows = [row["policy_v2"] for row in waves if isinstance(row.get("policy_v2"), dict)]
    policy_v2 = {"per_wave": policy_rows, "final": policy_rows[-1] if policy_rows else None}
    return {
        "persona": persona, "seed": seed, "file": path.name,
        "completed": int(data.get("completed", -1)), "lost_wave": data.get("lost_wave"),
        "hp_remaining": int(data.get("hp", -1)), **totals,
        "real_damage": total_damage, "duration": duration,
        "real_dps": total_damage / duration if duration else None,
        "mana_earned": income_mana, "mana_spent": spent,
        "stones_earned": stones_gained, "stones_spent": stones_spent,
        "spending_by_kind": split, "final_classes": dict(sorted(classes.items())),
        "final_equipped_passives": equipped,
        "final_equipped_passive_counts": dict(sorted(Counter(f"{p['passive']} T{p['tier']}" for p in equipped).items())),
        "final_recipe_depth": {"max": max(final_depths, default=0), "mean": statistics.fmean(final_depths) if final_depths else 0.0},
        "all_wave_recipe_depth": {"max": max(all_depths, default=0), "mean": statistics.fmean(all_depths) if all_depths else 0.0},
        "graft_trigger": combat.get("graft_trigger", 0),
        "graft_burst": combat.get("graft_burst", 0),
        "status_counts": status,
        "combat_counters": dict(sorted(combat.items())),
        "policy_v2": policy_v2,
        "process_receipt": {"valid_result": proc["valid_result"], "returncode": proc["returncode"]},
        "runtime_script_sha256": data.get("runtime_script_sha256", {}),
        "effective_spec_sha256": data.get("effective_spec_sha256"),
        "effective_towers_sha256": data.get("effective_towers_sha256"),
        "_raw_waves": [{"wave": int(w["wave"]), **{k: number(w.get(k), f"wave {k}") for k in ("hp_lost", "kills", "leaks", "real_damage", "duration", "spending", "stones_gained", "stone_spending", "gross_mana")}} for w in waves],
        "max_abs_damage_residual": max(abs(number(w.get("tower_damage_residual", 0), "residual")) for w in waves),
    }


def load_v2_csv(path: Path):
    grouped = {}
    with path.open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if row.get("cohort") != "accepted" or row.get("persona") not in LEGACY:
                continue
            key = (row["persona"], int(row["seed"]))
            waves = grouped.setdefault(key, {})
            wave = int(row["wave"])
            if wave in waves:
                raise ValueError(f"v2 accepted CSV duplicate {key} W{wave}")
            g = {k: 0.0 for k in ("hp_lost", "kills", "leaks", "real_damage", "duration", "spending", "stones_gained", "stone_spending", "gross_mana")}
            for field in g:
                value = row.get(field, "")
                if value != "":
                    g[field] += number(float(value), f"v2 CSV {field}")
            waves[wave] = g
    return grouped


def crosscheck(record, legacy):
    old = legacy.get((record["persona"], record["seed"]))
    if old is None:
        return {"available": False, "match": None, "reason": "no matching v2 CSV rows"}
    new_waves = {int(w["wave"]): w for w in record["_raw_waves"]}
    if set(new_waves) != set(old):
        return {"available": True, "match": False, "status": "RERUN_MISMATCH", "reason": "wave id sets differ", "v2_wave_ids": sorted(old), "v3_wave_ids": sorted(new_waves)}
    fields = {"hp_lost": "hp_lost", "kills": "kills", "leaks": "leaks", "real_damage": "real_damage",
              "duration": "duration", "spending": "spending", "stones_gained": "stones_gained", "stone_spending": "stone_spending", "gross_mana": "gross_mana"}
    deltas = {str(wave): {key: new_waves[wave][key] - old[wave][old_key] for key, old_key in fields.items()} for wave in sorted(old)}
    mismatches = [{"wave": int(w), "metric": k, "delta_v3_minus_v2": value} for w, metrics in deltas.items() for k, value in metrics.items() if abs(value) > EPS]
    match = not mismatches
    return {"available": True, "match": match, "status": "MATCH" if match else "RERUN_MISMATCH", "per_wave_deltas": deltas, "mismatches": mismatches}


def markdown(records):
    headers = ["Persona / seed", "Completed / lost", "HP lost", "Kills / leaks", "Real DPS", "Mana earned / spent", "Stones earned / spent", "Spending by kind (mana)", "Final classes", "Equipped passives", "Final depth max / mean", "Graft trigger / burst", "Status counts", "v2 check"]
    lines = ["# Bot v3 persona comparison", "", "Each row is one raw run. v2 cross-check uses the preserved wave CSV for the four unchanged personas; `MISMATCH` means at least one cumulative metric differs by more than 1e-5.", "", "| " + " | ".join(headers) + " |", "|" + "|".join(["---"] * len(headers)) + "|"]
    for r in records:
        lost = "—" if r["lost_wave"] is None else f"W{r['lost_wave']}"
        spending = ", ".join(f"{k}:{v['mana']:.0f}" for k, v in sorted(r["spending_by_kind"].items())) or "—"
        classes = ", ".join(f"{k}×{v}" for k, v in r["final_classes"].items()) or "—"
        passive = ", ".join(f"{k}×{v}" for k, v in r["final_equipped_passive_counts"].items()) or "—"
        statuses = ", ".join(f"{k.removeprefix('status.')}:{v:g}" for k, v in r["status_counts"].items()) or "—"
        check = r["v2_crosscheck"].get("status", "n/a")
        depth = r["final_recipe_depth"]
        vals = [f"{r['persona']} / {r['seed']}", f"{r['completed']} / {lost}", f"{r['hp_lost']:g}", f"{r['kills']:g} / {r['leaks']:g}", f"{r['real_dps']:.3f}", f"{r['mana_earned']:.2f} / {r['mana_spent']:.2f}", f"{r['stones_earned']:g} / {r['stones_spent']:g}", spending, classes, passive, f"{depth['max']:g} / {depth['mean']:.2f}", f"{r['graft_trigger']:g} / {r['graft_burst']:g}", statuses, check]
        lines.append("| " + " | ".join(str(v).replace("|", "\\|") for v in vals) + " |")
    lines.append("")
    return "\n".join(lines)


def main():
    from run_personas import WORK

    here = Path(__file__).resolve()
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--runs", type=Path, default=WORK / "runs", help="raw v3 results directory")
    ap.add_argument("--v2-csv", type=Path, default=here.parents[1] / "docs/research/bot_v2/persona-waves.csv")
    ap.add_argument("--output", type=Path, default=None, help="output directory (default: --runs)")
    args = ap.parse_args()
    runs = args.runs.resolve()
    out = (args.output or runs).resolve()
    legacy = load_v2_csv(args.v2_csv.resolve())
    records = []
    missing = []
    for persona in PERSONAS:
        for seed in SEEDS:
            path = runs / f"v3-{persona}-s{seed}.json"
            if not path.is_file():
                missing.append(path.name)
                continue
            record = parse_result(path, persona, seed, runs)
            record["v2_crosscheck"] = {"available": False, "match": None, "reason": "new fixed crafter persona"}
            records.append(record)
    if missing:
        raise ValueError("missing v3 raw run(s); no outputs written: " + ", ".join(missing))
    hash_sets = {}
    for path in sorted(runs.glob("v3-*-s*.json")):
        if path.name not in {r["file"] for r in records}:
            continue
        d = json.loads(path.read_text(encoding="utf-8"))
        hashes = d.get("runtime_script_sha256")
        if not isinstance(hashes, dict) or not hashes:
            raise ValueError(f"{path.name}: runtime source hashes missing")
        for source, digest in hashes.items():
            hash_sets.setdefault(source, set()).add(digest)
        hash_sets.setdefault("effective_spec_sha256", set()).add(d.get("effective_spec_sha256"))
        hash_sets.setdefault("effective_towers_sha256", set()).add(d.get("effective_towers_sha256"))
    hash_differences = {source: sorted(str(v) for v in values) for source, values in hash_sets.items() if len(values) != 1 or None in values}
    if hash_differences:
        raise ValueError("runtime/effective source hashes differ across 15-run cohort: " + json.dumps(hash_differences, sort_keys=True))
    crafter_policy_hashes = {r["policy_v2"].get("final", {}).get("policy_sha256") for r in records if r["persona"] == "crafter_v2"}
    if len(crafter_policy_hashes) != 1 or None in crafter_policy_hashes:
        raise ValueError(f"crafter_v2 policy hashes differ/missing: {crafter_policy_hashes}")
    policy_path = here.parent / "persona_crafter_v2.gd"
    if policy_path.is_file():
        actual_policy_hash = hashlib.sha256(policy_path.read_bytes()).hexdigest()
        if crafter_policy_hashes != {actual_policy_hash}:
            raise ValueError("crafter_v2 policy source hash does not match current persona_crafter_v2.gd")
    legacy = load_v2_csv(args.v2_csv.resolve())
    # Cross-check values after all source data is loaded.
    for r in records:
        if r["persona"] in LEGACY:
            r["v2_crosscheck"] = crosscheck(r, legacy)
        r.pop("_raw_waves", None)
    out.mkdir(parents=True, exist_ok=True)
    (out / "comparison.json").write_text(json.dumps({"schema": 1, "cohort_source_hashes": {k: next(iter(v)) for k, v in hash_sets.items()}, "crafter_v2_policy_sha256": next(iter(crafter_policy_hashes)), "runs": records}, ensure_ascii=False, indent=2, allow_nan=False) + "\n", encoding="utf-8")
    (out / "comparison.md").write_text(markdown(records), encoding="utf-8")
    mismatches = sum(r["v2_crosscheck"].get("status") == "RERUN_MISMATCH" for r in records)
    print(f"Wrote {out / 'comparison.md'} and {out / 'comparison.json'} ({len(records)} runs; {mismatches} v2 rerun mismatches)")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(f"analyze_bot_v3: {exc}", file=sys.stderr)
        raise SystemExit(2)
