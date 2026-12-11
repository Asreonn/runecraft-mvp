#!/usr/bin/env python3
"""Run locked, headless progression campaigns and export matched measurements."""
import argparse
import csv
import itertools
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import time


ROOT = Path(__file__).resolve().parents[2]
ARTIFACTS = ROOT / "tests/artifacts/progression"
POLICIES = (
    "adaptive_generalist", "concentrated_builder", "multi_front_defender",
    "mechanic_crafter", "economy_specialist", "explorer", "artifact_adapter",
    "support_architect",
)
TIERS = ("novice", "competent", "advanced")
DIRECTIONS = ("families", "grades", "bodies", "supporters", "artifacts", "economy", "balanced", "mechanics")
CHECKPOINTS = {1, 3, 5, 10, 15, 20}
TUNING = (7, 11, 19)
HELD_OUT = (73121, 73177, 73237)
LOCK = Path("work/locks/godot.lock")


def write_json(path, obj):
    pending = path.with_suffix(path.suffix + ".tmp")
    pending.write_text(json.dumps(obj, indent=2) + "\n", encoding="utf-8")
    pending.replace(path)


def shared_lock():
    # RUNECRAFT_GODOT_LOCK selects a parallel measurement slot (e.g. work/locks/godot_sim1.lock) when the machine
    # has room for more than one headless game; the default is the shared lock every agent uses.
    override = os.environ.get("RUNECRAFT_GODOT_LOCK", "")
    if override:
        path = Path(override)
        path = path if path.is_absolute() else ROOT / path
        if path.is_file():
            return path
    for project in (ROOT, *ROOT.parents):
        if (project / LOCK).is_file():
            return project / LOCK
    raise RuntimeError("Shared Godot lock is missing")


def run(game_dir, seed, policy, tier, account, variant, overlay=None, *,
        run_number=1, spending="balanced", account_file=None, resume=False):
    if resume and game_dir.exists():
        if (game_dir / "result.json").is_file() and (game_dir / "decisions.jsonl").is_file():
            return read_run(game_dir, seed, policy, tier, account, variant, run_number, spending, account_file)
        # Preserve the partial attempt and give its retry clean XDG directories.
        game_dir.rename(game_dir.with_name(f"{game_dir.name}-attempt-{time.time_ns()}"))
    game_dir.mkdir(parents=True, exist_ok=False)
    env = dict(os.environ)
    for xdg in ("DATA", "CONFIG", "CACHE"):
        local = game_dir / xdg.lower()
        local.mkdir()
        env[f"XDG_{xdg}_HOME"] = str(local)
    env.pop("RUNECRAFT_BALANCE_OVERRIDE", None)
    if overlay:
        env["RUNECRAFT_BALANCE_OVERRIDE"] = str(overlay)
    cmd = [
        "flock", "-w", "1200", str(shared_lock()), "timeout", "1200", "nice", "-n", "10",
        env.get("GODOT_BIN", "godot"), "--headless", "--path", str(ROOT),
        "--log-file", str(game_dir / "engine.log"), "--script", "res://tools/strategy_telemetry.gd", "--",
        "--seed", str(seed), "--policy", policy, "--tier", tier, "--maps", "3",
        "--max-waves", "480",
        "--policy-version", variant, "--account-state", account,
        "--run-number", str(run_number), "--spending", spending,
        "--out", str(game_dir / "result.json"), "--trace", str(game_dir / "decisions.jsonl"),
    ]
    if account_file:
        staged_account = game_dir / "account.json"
        if run_number > 1:
            shutil.copyfile(account_file, staged_account)
        cmd += ["--account-file", str(staged_account)]
    start = time.monotonic()
    with (game_dir / "stdout.log").open("w", encoding="utf-8") as log:
        status = subprocess.run(cmd, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=2450)
    if status.returncode:
        raise RuntimeError(f"Campaign failed (exit {status.returncode}): {game_dir / 'stdout.log'}")
    result = read_run(game_dir, seed, policy, tier, account, variant, run_number, spending, account_file)
    result["elapsed_with_lock_seconds"] = round(time.monotonic() - start, 3)
    return result


def read_run(game_dir, seed, policy, tier, account, variant, run_number, spending, account_file):
    stdout = (game_dir / "stdout.log").read_text(errors="replace")
    if "STRATEGY_TELEMETRY" not in stdout or re.search(r"SCRIPT ERROR:|Parse Error:", stdout):
        raise RuntimeError(f"Campaign failed: {game_dir / 'stdout.log'}")
    result_path = game_dir / "result.json"
    result = json.loads(result_path.read_text())
    identity = (seed, policy, tier, account, variant, run_number, spending)
    recorded = tuple(result[key] for key in (
        "seed", "policy", "tier", "account_state", "policy_version", "run_number", "spending",
    ))
    if recorded != identity or result["outcome"] not in ("castle_lost", "cleared"):
        raise RuntimeError(f"Unexpected campaign result: {result_path}")
    result["idle_currency_cases"] = idle_currency_cases(game_dir / "decisions.jsonl")
    if account_file:
        if not result["settlement"].get("final"):
            raise RuntimeError(f"Campaign did not settle: {result_path}")
        staged_copy = account_file.with_suffix(".pending.json")
        shutil.copyfile(game_dir / "account.json", staged_copy)
        staged_copy.replace(account_file)
    return result


def idle_currency_cases(path):
    """Classify each done decision against the available actions and scores in its own state."""
    cases = []
    with path.open(encoding="utf-8") as file:
        for line in file:
            trace = json.loads(line)
            chosen = trace.get("chosen", {})
            wallet = trace.get("wallet", {})
            if not isinstance(chosen, dict):
                continue
            stopped_on_failure = trace.get("ok") is False and trace.get("counterfactual_state") == "after_rejected_action"
            if (chosen.get("action") != "done" and not stopped_on_failure) or not wallet:
                continue
            if wallet["mana"] < 120 and wallet["stones"] < 16:
                continue
            candidates = trace.get("counterfactual_candidates", trace.get("candidates", []))
            available = [c for c in candidates if not c["blocked"]]
            counterfactual = trace.get("counterfactual", {})
            classification = "no_legal_candidate"
            if counterfactual.get("action", "done") != "done":
                classification = "legacy_skipped_positive_candidate"
            elif available:
                classification = "available_below_policy_threshold"
            if stopped_on_failure:
                classification = "legacy_action_rejected_aborted_prep"
            cases.append({"map": trace["map"], "wave": trace["wave"], "wallet": wallet,
                          "wallet_after": trace.get("wallet_after"), "engine_message": trace.get("engine_message"),
                          "classification": classification, "reason": chosen.get("reason"),
                          "best_legal": available[0] if available else None,
                          "candidate_count": len(candidates)})
    return cases


def compact(result):
    row = {k: result[k] for k in (
        "seed", "policy", "tier", "policy_version", "account_state", "spending", "run_number",
        "outcome", "campaign_completed", "map_reached", "maps_cleared",
        "death_wave", "total_waves_cleared", "wall_seconds", "combat_wall_seconds",
        "combat_seconds", "xp_earned", "grace_points_earned", "hrp_earned",
        "specialization_points_earned", "xp_per_combat_hour", "mana_end", "stones_end",
        "total_grafts", "total_scouts", "total_pois", "total_merchant_buys", "towers_final",
        "supporters_final", "artifacts", "champion_leaks_count", "champion_first_leaks",
        "account_before", "account_after", "run_unlocks", "unlocks_bought", "camps_by_biome",
    )}
    telemetry = result["economy_telemetry"]
    row.update({
        "distinct_recipes": len(telemetry["recipes"]),
        "distinct_families": len(telemetry["families"]),
        "distinct_bodies": len(telemetry["bodies"]),
        "champions_defeated": len(telemetry["champions_defeated"]),
        "camps_destroyed": sum(b["destroyed"] for b in result["camps_by_biome"].values()),
        "build_families": telemetry["families"],
        "build_bodies": telemetry["bodies"],
        "artifact_offers": len(telemetry["artifact_offers"]),
        "artifact_taken": sum(len(e["artifacts_taken"]) for e in telemetry["events"]),
        "idle_currency_cases": result["idle_currency_cases"],
        "gameplay_seconds": result["combat_seconds"] + telemetry["scout_seconds"],
        "xp_per_wall_hour": 3600 * result["xp_earned"] / max(0.001, result["wall_seconds"]),
    })
    return row


def export(output, name, rows):
    path = output / f"{name}.csv"
    pending = path.with_suffix(".csv.tmp")
    with pending.open("w", newline="", encoding="utf-8") as file:
        writer = csv.DictWriter(file, fieldnames=list(rows[0]))
        writer.writeheader()
        for row in rows:
            writer.writerow({k: json.dumps(v, separators=(",", ":")) if isinstance(v, (list, dict)) else v
                             for k, v in row.items()})
    pending.replace(path)
    write_json(output / f"{name}.json", rows)


def matrix(args, output, overlays):
    rows = []
    fixtures = json.loads((ROOT / "tools/progression/account_states.json").read_text())["states"]
    accounts = list(dict.fromkeys(
        item for name in args.accounts for item in (fixtures if name == "all" else [name])
    ))
    for account in accounts:
        if account not in fixtures and account != "diagnostic":
            raise ValueError(f"Unknown account: {account}")
    cells = itertools.product(args.seeds, accounts, args.tiers, args.policies, args.versions, overlays)
    for index, (seed, account, tier, policy, version, (label, overlay)) in enumerate(cells, 1):
        folder = f"{index:04d}-{seed}-{account.replace('/', '-')}-{tier}-{policy}-{version}-{label}"
        result = run(output / folder, seed, policy, tier, account, version, overlay, resume=args.resume)
        row = {"experiment": label, "seed_split": args.split, "result": f"{folder}/result.json", **compact(result)}
        rows.append(row)
        group = "diagnostic" if account == "diagnostic" else "matrix"
        export(output, group, [r for r in rows if (r["account_state"] == "diagnostic") == (group == "diagnostic")])
        print(f"{folder} M{row['map_reached']} W{row['total_waves_cleared']} XP+{row['xp_earned']}", flush=True)
    comparisons = []
    matched = {}
    for row in rows:
        if row["account_state"] == "diagnostic":
            continue
        key = tuple(row[k] for k in ("seed", "account_state", "tier", "policy", "experiment"))
        matched.setdefault(key, {})[row["policy_version"]] = row
    for pair in matched.values():
        if set(pair) != {"legacy", "improved"}:
            continue
        legacy, improved = pair["legacy"], pair["improved"]
        comparisons.append({
            **{k: legacy[k] for k in ("seed", "account_state", "tier", "policy", "experiment")},
            **{k + "_delta": improved[k] - legacy[k] for k in (
                "total_waves_cleared", "map_reached", "xp_earned", "mana_end", "stones_end",
                "total_scouts", "artifact_offers", "artifact_taken", "distinct_recipes",
            )},
            "legacy": legacy["result"], "improved": improved["result"],
        })
    if comparisons:
        export(output, "matched_policy_comparison", comparisons)


def persistent(args, output, overlays):
    rows = []
    for seed, spending, (label, overlay) in itertools.product(args.seeds, args.spending, overlays):
        for policy in [args.policy] + (["deliberate_loss"] if args.deliberate_loss else []):
            parent = output / f"{seed}-{spending}-{policy}-{label}"
            file = parent / "account.json"
            best = (-1, -1)
            stagnation = 0
            previous_actions = set()
            previous_families = set()
            for index in range(1, args.runs + 1):
                # Matched starting world sequences across spending directions; optionally hold the world constant.
                world = seed if args.fixed_world else (seed + (index - 1) * 104729) % 2147483647
                folder = parent / f"run-{index:02d}"
                result = run(folder, world, policy, args.tier, "fresh/balanced", "improved", overlay,
                             run_number=index, spending=spending, account_file=file, resume=args.resume)
                current = (result["map_reached"], result["total_waves_cleared"])
                improved = current > best
                stagnation = 0 if improved else stagnation + 1
                if improved:
                    best = current
                event_kinds = {e["action"] for e in result["economy_telemetry"]["events"] if e["ok"]}
                current_families = set(result["economy_telemetry"]["families"])
                rows.append({
                    "experiment": label, "seed_split": args.split, "series_seed": seed,
                    "result": str(folder.relative_to(output) / "result.json"),
                    "checkpoint": index in CHECKPOINTS, "new_best": improved, "stagnation_runs": stagnation,
                    "action_categories_added": sorted(event_kinds - previous_actions),
                    "action_categories_dropped": sorted(previous_actions - event_kinds),
                    "build_families_added": sorted(current_families - previous_families),
                    "build_families_dropped": sorted(previous_families - current_families),
                    **compact(result),
                })
                previous_actions = event_kinds
                previous_families = current_families
                export(output, "persistent", rows)
                print(f"{parent.name} run={index} M{current[0]} W{current[1]} XP+{result['xp_earned']}", flush=True)
                if policy == "deliberate_loss":
                    break
    rates = []
    key = lambda r: (r["series_seed"], r["spending"], r["policy"], r["experiment"])
    for group in sorted({key(r) for r in rows}):
        series = [r for r in rows if key(r) == group]
        xp = sum(r["xp_earned"] for r in series)
        rates.append({"series_seed": group[0], "spending": group[1], "policy": group[2], "experiment": group[3],
                      "runs": len(series), "xp": xp, "xp_per_gameplay_hour": 3600 * xp / sum(r["gameplay_seconds"] for r in series),
                      "xp_per_wall_hour": 3600 * xp / sum(r["wall_seconds"] for r in series)})
    export(output, "rates", rates)


def load_overlays(args, output):
    overlays = [("default", None)]
    if args.overrides:
        variants = json.loads(args.overrides.read_text())
        if not isinstance(variants, dict):
            raise ValueError("Overrides must be a mapping of variant labels to file overlays")
        for label, overlay in variants.items():
            if not re.fullmatch(r"[a-zA-Z0-9_-]+", label) or label == "default":
                raise ValueError(f"Invalid override label: {label}")
            if not isinstance(overlay, dict) or set(overlay) != {"files"} or not isinstance(overlay["files"], dict):
                raise ValueError(f"{label}: expected a files mapping")
            for target, patch in overlay["files"].items():
                if not re.fullmatch(r"data/[a-zA-Z0-9_.-]+\.json", target) or not (ROOT / target).is_file() or not isinstance(patch, dict):
                    raise ValueError(f"{label}: invalid overlay target {target}")
            path = output / f"override-{label}.json"
            if path.exists() and json.loads(path.read_text()) != overlay:
                raise ValueError(f"Resume overlay changed: {label}")
            write_json(path, overlay)
            overlays.append((label, path))
    return overlays


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, help="New directory name beneath tests/artifacts/progression")
    parser.add_argument("--split", choices=("held-out", "tuning", "custom"), default="held-out")
    parser.add_argument("--seeds", type=int, nargs="+", help="Explicit seeds for the custom split")
    parser.add_argument("--overrides", type=Path, help="JSON variant labels mapped to existing file overlays")
    parser.add_argument("--resume", action="store_true", help="Reuse completed runs from a stopped batch")
    sub = parser.add_subparsers(dest="mode", required=True)
    m = sub.add_parser("matrix")
    m.add_argument("--accounts", nargs="+", help="State IDs, all legal states with all, or diagnostic", default=["fresh/balanced", "developing/grades", "advanced/supporters"])
    m.add_argument("--tiers", nargs="+", choices=TIERS, default=list(TIERS))
    m.add_argument("--policies", nargs="+", choices=POLICIES, default=list(POLICIES))
    m.add_argument("--versions", nargs="+", choices=("legacy", "improved"), default=["improved"])
    p = sub.add_parser("persistent")
    p.add_argument("--spending", nargs="+", choices=DIRECTIONS, default=["families", "economy"])
    p.add_argument("--runs", type=int, choices=range(1, 21), default=20)
    p.add_argument("--policy", choices=POLICIES, default="adaptive_generalist")
    p.add_argument("--tier", choices=TIERS, default="advanced")
    p.add_argument("--fixed-world", action="store_true")
    p.add_argument("--deliberate-loss", action="store_true")
    args = parser.parse_args()
    if (args.seeds is None) == (args.split == "custom"):
        parser.error("Pass explicit seeds only with --split custom")
    if args.seeds is None:
        args.seeds = list(HELD_OUT if args.split == "held-out" else TUNING)
    if any(not 0 <= s < 2147483647 for s in args.seeds) or len(set(args.seeds)) != len(args.seeds):
        parser.error("Seeds must be unique and in the campaign's supported range")
    if not re.fullmatch(r"[a-zA-Z0-9_-]+", args.output):
        parser.error("Output must be a single directory name")
    output = ARTIFACTS / args.output
    output.mkdir(parents=True, exist_ok=args.resume)
    overlays = load_overlays(args, output)
    manifest = {k: v for k, v in vars(args).items() if k not in ("resume", "overrides")}
    manifest["overrides"] = [k for k, _ in overlays]
    manifest_path = output / "manifest.json"
    if manifest_path.exists() and json.loads(manifest_path.read_text()) != manifest:
        raise ValueError("Resume arguments differ from the original experiment")
    write_json(manifest_path, manifest)
    (matrix if args.mode == "matrix" else persistent)(args, output, overlays)


if __name__ == "__main__":
    main()
