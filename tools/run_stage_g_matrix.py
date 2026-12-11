#!/usr/bin/env python3
"""Generic headless campaign measurement batch runner for Gameplay V2 fair bots.

Runs the tier ladder, strategy spread, and tower-price-cap A/B suites via
`tools/strategy_telemetry.gd` under the shared Godot lock with hard timeouts
and `nice -n 10`. All outputs stay inside `tests/artifacts/stage_g/`.
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
OUT_ROOT = REPO_ROOT / "tests" / "artifacts" / "stage_g"
DEFAULT_LOCK = REPO_ROOT.parent.parent / "locks" / "godot.lock"

TIER_SEEDS = [1, 3, 7, 11, 19, 23, 42, 83244]
TIERS = ["novice", "competent", "advanced"]

SPREAD_SEEDS = [7, 11, 19]
POLICIES = [
    "concentrated_builder",
    "multi_front_defender",
    "mechanic_crafter",
    "economy_specialist",
    "explorer",
    "artifact_adapter",
    "support_architect",
    "adaptive_generalist",
]

CAP_SEEDS = [7, 11, 19]
CAP_VARIANTS = [
    ("cap12", 12.0),
    ("cap8", 8.0),
    ("nocap", 1000000.0),
]


def ensure_override_file(label: str, max_mult: float) -> Path:
    ov_dir = OUT_ROOT / "overrides"
    ov_dir.mkdir(parents=True, exist_ok=True)
    path = ov_dir / f"{label}.json"
    payload = {
        "data/camps_v2.json": {
            "economy": {
                "tower_price_max_mult": max_mult,
            }
        }
    }
    path.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    return path


def run_one(
    *,
    policy: str,
    tier: str,
    seed: int,
    maps: int,
    max_waves: int,
    out_json: Path,
    lock_path: Path,
    override_path: Path | None = None,
    timeout_s: int = 1500,
    force: bool = False,
) -> dict:
    out_json.parent.mkdir(parents=True, exist_ok=True)
    if out_json.exists() and not force:
        try:
            data = json.loads(out_json.read_text(encoding="utf-8"))
            if data.get("policy") == policy and data.get("tier") == tier and data.get("seed") == seed:
                return {"skipped": True, "summary": data}
        except Exception:
            pass

    cmd = [
        "flock",
        str(lock_path),
        "timeout",
        str(timeout_s),
        "nice",
        "-n",
        "10",
        "godot",
        "--headless",
        "--path",
        str(REPO_ROOT),
        "--script",
        "res://tools/strategy_telemetry.gd",
        "--",
        "--policy",
        policy,
        "--tier",
        tier,
        "--seed",
        str(seed),
        "--maps",
        str(maps),
        "--roads",
        "1",
        "--max-waves",
        str(max_waves),
        "--out",
        str(out_json),
    ]
    env = os.environ.copy()
    if override_path is not None:
        env["RUNECRAFT_BALANCE_OVERRIDE"] = str(override_path)
    else:
        env.pop("RUNECRAFT_BALANCE_OVERRIDE", None)

    t0 = time.monotonic()
    proc = subprocess.run(
        cmd,
        cwd=str(REPO_ROOT),
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    elapsed = round(time.monotonic() - t0, 2)
    log_path = out_json.with_suffix(".log")
    log_path.write_text(proc.stdout, encoding="utf-8")

    if proc.returncode != 0 or not out_json.exists():
        raise RuntimeError(
            f"Run failed rc={proc.returncode} ({policy}/{tier}/s{seed}) in {elapsed}s; log={log_path}"
        )

    data = json.loads(out_json.read_text(encoding="utf-8"))
    return {"skipped": False, "elapsed_s": elapsed, "summary": data}


def build_jobs(suites: set[str]) -> list[dict]:
    jobs: list[dict] = []
    if "tier" in suites:
        for tier in TIERS:
            for seed in TIER_SEEDS:
                jobs.append(
                    {
                        "suite": "tier_ladder",
                        "label": f"{tier}_s{seed}",
                        "policy": "adaptive_generalist",
                        "tier": tier,
                        "seed": seed,
                        "maps": 3,
                        "max_waves": 60,
                        "out": OUT_ROOT / "tier_ladder" / f"{tier}_s{seed}.json",
                        "override": None,
                    }
                )
    if "spread" in suites:
        for policy in POLICIES:
            for seed in SPREAD_SEEDS:
                jobs.append(
                    {
                        "suite": "strategy_spread",
                        "label": f"{policy}_s{seed}",
                        "policy": policy,
                        "tier": "advanced",
                        "seed": seed,
                        "maps": 1,
                        "max_waves": 30,
                        "out": OUT_ROOT / "strategy_spread" / f"{policy}_s{seed}.json",
                        "override": None,
                    }
                )
    if "cap" in suites:
        for cap_label, max_mult in CAP_VARIANTS:
            ov = ensure_override_file(cap_label, max_mult)
            for seed in CAP_SEEDS:
                jobs.append(
                    {
                        "suite": "cap_ab",
                        "label": f"{cap_label}_s{seed}",
                        "policy": "adaptive_generalist",
                        "tier": "advanced",
                        "seed": seed,
                        "maps": 3,
                        "max_waves": 60,
                        "out": OUT_ROOT / "cap_ab" / f"{cap_label}_s{seed}.json",
                        "override": ov,
                    }
                )
    return jobs


def main() -> int:
    ap = argparse.ArgumentParser(description="Run Gameplay V2 Stage G campaign measurement matrix.")
    ap.add_argument(
        "--suites",
        default="tier,spread,cap",
        help="Comma-separated suites to run: tier,spread,cap",
    )
    ap.add_argument("--lock", default=str(DEFAULT_LOCK), help="Shared flock path")
    ap.add_argument("--timeout", type=int, default=1500, help="Hard per-run timeout in seconds")
    ap.add_argument("--force", action="store_true", help="Re-run even if output JSON exists")
    args = ap.parse_args()

    suites = {s.strip() for s in args.suites.split(",") if s.strip()}
    lock_path = Path(args.lock)
    jobs = build_jobs(suites)
    OUT_ROOT.mkdir(parents=True, exist_ok=True)

    print(f"Starting Stage G matrix: {len(jobs)} jobs (suites={sorted(suites)}), lock={lock_path}", flush=True)
    t_all = time.monotonic()
    manifest_rows = []
    for idx, job in enumerate(jobs, 1):
        res = run_one(
            policy=job["policy"],
            tier=job["tier"],
            seed=job["seed"],
            maps=job["maps"],
            max_waves=job["max_waves"],
            out_json=job["out"],
            lock_path=lock_path,
            override_path=job["override"],
            timeout_s=args.timeout,
            force=args.force,
        )
        s = res["summary"]
        tag = "SKIP" if res["skipped"] else f"{res['elapsed_s']:.1f}s"
        print(
            f"[{idx:02d}/{len(jobs):02d}] {job['suite']}/{job['label']} ({tag}) -> "
            f"map={s['map_reached']} wave={s['waves_cleared']} out={s['outcome']} "
            f"m1={s['map1_cleared']} bought={s['towers_bought_total']} "
            f"lastP={s['last_tower_stone_price']} cap={s['tower_price_cap_bound_any_buy']} "
            f"champL={s['champion_leaks_count']}/{s['champion_leaks_castle_damage']} "
            f"grafts={s['total_grafts']} fams={s['distinct_families']}",
            flush=True,
        )
        manifest_rows.append(
            {
                "suite": job["suite"],
                "label": job["label"],
                "json": str(job["out"].relative_to(REPO_ROOT)),
                "policy": s["policy"],
                "tier": s["tier"],
                "seed": s["seed"],
                "tower_price_max_mult": s["economy_params"]["tower_price_max_mult"],
                "outcome": s["outcome"],
                "map1_cleared": s["map1_cleared"],
                "map_reached": s["map_reached"],
                "waves_cleared": s["waves_cleared"],
                "death_wave": s["death_wave"],
                "towers_bought_total": s["towers_bought_total"],
                "last_tower_stone_price": s["last_tower_stone_price"],
                "cap_bound": s["tower_price_cap_bound_any_buy"],
            }
        )

    total_elapsed = round(time.monotonic() - t_all, 1)
    manifest_path = OUT_ROOT / "manifest.json"
    manifest_path.write_text(
        json.dumps({"total_elapsed_s": total_elapsed, "jobs": manifest_rows}, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"DONE {len(jobs)} jobs in {total_elapsed}s. Manifest: {manifest_path}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
