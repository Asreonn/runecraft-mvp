#!/usr/bin/env python3
"""Reject unmatched inputs and check the A instrumentation against native combat."""
import argparse
from collections import defaultdict
from copy import deepcopy
import json
from pathlib import Path


def load(directory, name):
    return json.loads((directory / (name + ".json")).read_text())


def gameplay(result):
    result = deepcopy(result)
    result["events"] = {k: v for k, v in result["events"].items() if not k.startswith("v2.")}
    return result


def metrics(result):
    ev = result["events"]
    return dict(damage=result["damage"]["real_total"], poison_damage=ev.get("real.poison", 0),
                threshold_damage=ev.get("real.light", 0), thresholds=ev.get("threshold.poison", 0),
                kills=result["enemies"]["killed"], leaks=result["enemies"]["leaked"],
                spawned=result["enemies"]["spawned"], alive_end=result["enemies"]["alive_end"],
                wave=result["enemies"]["wave_reached"], ticks=ev.get("tick.poison", 0),
                uptime_s=ev.get("v2.poison_enemy_seconds", 0), enemy_s=ev.get("v2.enemy_seconds", 0),
                instance_s=ev.get("v2.poison_instance_seconds", 0), stack_s=ev.get("v2.poison_stack_seconds", 0))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=Path, required=True)
    args = ap.parse_args()
    directory = args.runs.resolve()
    manifest = load(directory, "manifest")
    assert len({x["name"] for x in manifest}) == len(manifest)
    assert all(x["returncode"] == 0 and x["valid_result"] and not x["script_error"] for x in manifest)
    native_checks, repeat_checks, pairs = [], [], []
    for entry in manifest:
        name = entry["name"]
        if name.endswith("-native"):
            assert gameplay(load(directory, name)) == gameplay(load(directory, name[:-7])), name
            native_checks.append(name)
        elif name.endswith("-repeat"):
            assert load(directory, name) == load(directory, name[:-7]), name
            repeat_checks.append(name)
        elif name.endswith("-A"):
            a, b = [load(directory, name[:-1] + arm) for arm in ["A", "B"]]
            configs = [deepcopy(x["experiment"]) for x in [a, b]]
            assert [x.pop("fracture_arm") for x in configs] == ["A", "B"]
            assert configs[0] == configs[1], name
            assert a["measured_s"] == b["measured_s"]
            for key in ["cell", "rolls", "recipe", "class", "rarity", "passives"]:
                assert a["towers"][0][key] == b["towers"][0][key], (name, key)
            assert a["enemies"]["spawned"] == b["enemies"]["spawned"], name
            case_mode, seed = name[:-2].rsplit("-s", 1)
            ma, mb = metrics(a), metrics(b)
            assert 0 <= ma["uptime_s"] <= ma["enemy_s"] + 0.02
            assert 0 <= mb["uptime_s"] <= mb["enemy_s"] + 0.02
            pairs.append(dict(case=case_mode, seed=int(seed), measured_s=a["measured_s"], A=ma, B=mb,
                              damage_change_pct=100 * (mb["damage"] / ma["damage"] - 1)))
    grouped = defaultdict(list)
    for pair in pairs:
        grouped[pair["case"]].append(pair)
    aggregates = []
    for case, members in sorted(grouped.items()):
        row = dict(case=case, seeds=sorted(x["seed"] for x in members))
        for arm in ["A", "B"]:
            totals = {key: sum(x[arm][key] for x in members) for key in members[0][arm]
                      if key not in ["wave"]}
            totals["uptime_pct"] = 100 * totals["uptime_s"] / totals["enemy_s"]
            totals["mean_stacks_when_poisoned"] = totals["stack_s"] / totals["instance_s"]
            row[arm] = totals
        row["damage_change_pct"] = 100 * (row["B"]["damage"] / row["A"]["damage"] - 1)
        aggregates.append(row)
    result = dict(valid_runs=len(manifest), matched_pairs=len(pairs), native_exact_matches=native_checks,
                  deterministic_exact_repeats=repeat_checks, pairs=pairs, aggregates=aggregates)
    (directory / "analysis.json").write_text(json.dumps(result, indent=2) + "\n")
    lines = ["| Senaryo (3 tohum toplamı) | HP hasarı A→B | Değişim | Eşik A→B | Ölüm A→B | Sızma A→B | Zehir aktifliği A→B |",
             "|---|---:|---:|---:|---:|---:|---:|"]
    for x in aggregates:
        a, b = x["A"], x["B"]
        lines.append(f'| {x["case"]} | {a["damage"]:.2f}→{b["damage"]:.2f} | %{x["damage_change_pct"]:+.2f} | '
                     f'{a["thresholds"]:g}→{b["thresholds"]:g} | {a["kills"]}→{b["kills"]} | '
                     f'{a["leaks"]}→{b["leaks"]} | %{a["uptime_pct"]:.2f}→%{b["uptime_pct"]:.2f} |')
    (directory / "table.md").write_text("\n".join(lines) + "\n")
    print(f'PASS: {len(manifest)} runs, {len(pairs)} pairs, {len(native_checks)} native exact matches, {len(repeat_checks)} exact repeats')


if __name__ == "__main__":
    main()
