#!/usr/bin/env python3
"""Export reproducible progression, paired-policy, economy and artifact tables."""
import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path
from statistics import median


ROOT = Path(__file__).resolve().parents[2]
ARTIFACTS = ROOT / "tests/artifacts/progression"
CHECKPOINTS = (1, 3, 5, 10, 15, 20)


def read_json(path):
    # A producer may be replacing a table while a live queue is running.
    for _ in range(3):
        try:
            return json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            continue
    raise ValueError(f"Could not read a complete JSON snapshot: {path}")


def export(output, name, rows):
    (output / f"{name}.json").write_text(json.dumps(rows, indent=2) + "\n", encoding="utf-8")
    if not rows:
        return
    fields = list(dict.fromkeys(k for row in rows for k in row))
    with (output / f"{name}.csv").open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields)
        writer.writeheader()
        for row in rows:
            writer.writerow({k: json.dumps(v, separators=(",", ":")) if isinstance(v, (list, dict)) else v
                             for k, v in row.items()})


def trajectories(grouped):
    for (batch, seed, spending, tier, policy, variant), rows in sorted(grouped.items()):
        rows.sort(key=lambda r: r["run_number"])
        end = rows[-1]["account_after"]
        xp = sum(r["xp_earned"] for r in rows)
        game_seconds = sum(r["gameplay_seconds"] for r in rows)
        first = rows[0]["account_before"]
        yield {
            "batch": batch, "series_seed": seed, "spending": spending, "tier": tier,
            "policy": policy, "variant": variant, "runs": len(rows),
            "map_reach": dict(sorted(Counter(r["map_reached"] for r in rows).items())),
            "campaign_clears": sum(r["campaign_completed"] for r in rows),
            "xp_total": xp, "xp_median": median(r["xp_earned"] for r in rows),
            "grace_earned": end["grace_earned"] - first["grace_earned"],
            "hrp_earned": end["hrp_earned"] - first["hrp_earned"],
            "level_end": end["level"], "rune_grade_cap_end": end["rune_grade_cap"],
            "body_grade_cap_end": end["body_grade_cap"],
            "world_after_run_one_changes": any(r["seed"] != rows[0]["seed"] for r in rows),
            "checkpoint": {r["run_number"]: {
                "biome": r["map_reached"], "global_clears": r["total_waves_cleared"],
                "xp": r["xp_earned"], "level": r["account_after"]["level"], "stagnation": r["stagnation_runs"],
            } for r in rows if r["run_number"] in CHECKPOINTS},
            "longest_stagnation": max(r["stagnation_runs"] for r in rows),
            "xp_per_gameplay_hour": round(3600 * xp / game_seconds, 2) if game_seconds else None,
            "xp_per_wall_hour": round(3600 * xp / sum(r["wall_seconds"] for r in rows), 2),
            "wall_seconds": round(sum(r["wall_seconds"] for r in rows), 2),
        }


def contrasts(grouped, control, treatment):
    for key, variants in sorted(grouped.items()):
        if control not in variants or treatment not in variants:
            continue
        before, after = variants[control], variants[treatment]
        yield {
            "match": key, "control": control, "treatment": treatment,
            **{k + "_delta": after[k] - before[k] for k in (
                "map_reached", "total_waves_cleared", "xp_earned", "total_scouts",
                "artifact_offers", "artifact_taken", "mana_end", "stones_end", "towers_final", "supporters_final",
            )},
        }


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--output", type=Path, required=True)
    cli.add_argument("batches", type=Path, nargs="+")
    args = cli.parse_args()
    output = args.output.resolve()
    if not output.is_relative_to(ARTIFACTS) or output == ARTIFACTS:
        cli.error("Output must be below the local progression artifacts directory")
    output.mkdir(parents=True, exist_ok=True)
    groups, policy_pairs, overrides = defaultdict(list), defaultdict(dict), defaultdict(dict)
    controlled, wave_rows, biome_rows, artifacts, idle_rows = [], [], [], [], []
    acquisitions, grades, wallets, actions = [], [], [], []
    receipts = []
    for batch in args.batches:
        inputs = [x for x in ("persistent", "matrix", "diagnostic") if (batch / f"{x}.json").is_file()]
        counts = {}
        for kind in inputs:
            table = read_json(batch / f"{kind}.json")
            counts[kind] = len(table)
            for row in table:
                raw = read_json(batch / row["result"])
                dimensions = {"batch": batch.name, **{k: row[k] for k in (
                    "seed", "account_state", "policy", "tier", "policy_version", "run_number", "spending",
                )}, "experiment": row.get("experiment", "default")}
                if kind == "persistent":
                    groups[batch.name, row["series_seed"], row["spending"], row["tier"], row["policy"], row["experiment"]].append(row)
                elif kind == "matrix":
                    same = tuple(row[k] for k in ("seed", "account_state", "tier", "policy"))
                    policy_pairs[(batch.name, *same, row["experiment"])][row["policy_version"]] = row
                    overrides[(batch.name, *same, row["policy_version"])][row["experiment"]] = row
                    controlled.append({**dimensions, **{k: row[k] for k in (
                        "map_reached", "total_waves_cleared", "xp_earned", "mana_end", "stones_end", "artifact_taken",
                    )}})
                for wave in raw["wave_logs"]:
                    wave_rows.append({**dimensions, **{k: wave[k] for k in (
                        "map", "wave", "mana_start", "mana_earned", "mana_spent", "mana_end", "stones_start",
                        "stones_earned", "stones_spent", "stones_end", "rune_mana_earned", "active_fronts",
                    )}, "board_prep": wave["board_prep"], "board_end": wave["board_end"]})
                telemetry = raw["economy_telemetry"]
                wallets.append({**dimensions,
                    "mana_residual": round(raw["start_mana"] + raw["total_mana_earned"]
                                           - raw["total_mana_spent"] - raw["mana_end"], 3),
                    "stone_residual": raw["start_stones"] + raw["total_stones_earned"]
                                      - raw["total_stones_spent"] - raw["stones_end"],
                })
                grade_milestones = telemetry.get("rune_grade_milestones", {})
                for family, reached in grade_milestones.items():
                    grades.extend({**dimensions, "family": family, **event} for event in reached.values())
                for event in telemetry["events"]:
                    actions.append({**dimensions, **event})
                    for artifact in event["artifacts_taken"]:
                        acquisitions.append({**dimensions, "map": event["map"], "wave": event["wave"],
                                             "action": event["action"], "artifact": artifact})
                for biome, values in telemetry["biomes"].items():
                    biome_rows.append({**dimensions, "biome": int(biome), **values})
                wave_offsets = Counter()
                for wave in raw["wave_logs"]:
                    wave_offsets[int(wave["map"])] += 1
                for offer in telemetry["artifact_offers"]:
                    biome = int(offer["map"])
                    global_wave = sum(n for m, n in wave_offsets.items() if m < biome) + int(offer["wave"])
                    artifacts.append({**dimensions, **offer, "global_wave": global_wave})
                for case in row["idle_currency_cases"]:
                    idle_rows.append({**dimensions, **case, "receipt": row["result"]})
        receipts.append({"batch": batch.name, "input": str(batch.resolve()), "tables": counts})
    labels = sorted({label for group in overrides.values() for label in group if label != "default"})
    overlay_pairs = [r for label in labels for r in contrasts(overrides, "default", label)]
    overlay_pairs += [r for label in ("g118_split", "g118_split_sup110") for r in contrasts(overrides, "g118", label)]
    for name, rows in (
        ("inputs", receipts), ("trajectories", list(trajectories(groups))), ("controlled", controlled),
        ("matched_policy", list(contrasts(policy_pairs, "legacy", "improved"))),
        ("matched_variants", overlay_pairs), ("wave_economy", wave_rows), ("biome_economy", biome_rows),
        ("economy_actions", actions),
        ("artifact_timing", artifacts), ("artifact_acquisitions", acquisitions),
        ("rune_grade_timing", grades), ("wallet_reconciliation", wallets), ("idle_currency", idle_rows),
    ):
        export(output, name, rows)
        print(f"{name}: {len(rows)}")


if __name__ == "__main__":
    main()
