#!/usr/bin/env python3
"""Finite Fracture pairs; no mutation of the shipped spec or combat source."""
import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
from copy import deepcopy
import hashlib
import json
import os
from pathlib import Path
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
CASES = [
    ("g3-pure-t5", "poison3", 5),
    ("g3-threshold-t1", "poison3{toxic_stack:[light1]}", 1),
    ("g3-threshold-t5", "poison3{toxic_stack:[light1]}", 5),
    ("g5-threshold-t5", "poison5{toxic_stack:[light1]}", 5),
]


def execute(directory, name, cfg, native=False):
    exp, out, log, engine = [directory / (name + suffix) for suffix in
                             [".exp.json", ".json", ".log", ".engine.log"]]
    exp.write_text(json.dumps(cfg, indent=2) + "\n")
    env = dict(os.environ, GODOT_SILENCE_ROOT_WARNING="1", PYTHONDONTWRITEBYTECODE="1")
    for kind in ["DATA", "CONFIG", "CACHE"]:
        target = ROOT / "tests/artifacts" / ("xdg-" + kind.lower())
        target.mkdir(parents=True, exist_ok=True)
        env["XDG_" + kind + "_HOME"] = str(target)
    command = ["timeout", "--kill-after=5", "80", os.environ.get("GODOT_BIN", "godot"),
               "--headless", "--fixed-fps", "60", "--path", str(ROOT), "--log-file", str(engine),
               "--script", "res://tools/sandbox.gd" if native else "res://tools/passive_v2_sandbox.gd",
               "--", "--exp", str(exp), "--world", "classic", "--seed", str(cfg["seed"]), "--out", str(out)]
    start = time.monotonic()
    with log.open("w") as handle:
        proc = subprocess.Popen(command, cwd=ROOT, env=env, stdout=handle, stderr=subprocess.STDOUT)
        pid = proc.pid
        rc = proc.wait()
    diagnostic = log.read_text()
    valid = False
    if rc == 0 and out.is_file():
        result = json.loads(out.read_text())
        valid = bool(result.get("towers")) and result.get("measured_s", 0) > 0
    bad = any(x in diagnostic for x in ["SCRIPT ERROR:", "Parse Error:", "SANDBOX_ERROR", "Assertion failed"])
    row = dict(name=name, pid=pid, command=command, timeout_seconds=80, returncode=rc,
               wall_seconds=round(time.monotonic() - start, 3), valid_result=valid, script_error=bad)
    print(name, "OK" if rc == 0 and valid and not bad else "FAILED", flush=True)
    return row


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out-dir", type=Path, default=ROOT / "tests/artifacts/passive-v2")
    ap.add_argument("--jobs", type=int, default=2)
    ap.add_argument("--seeds", nargs="+", type=int, default=[3, 7, 19])
    args = ap.parse_args()
    directory = args.out_dir.resolve()
    directory.mkdir(parents=True, exist_ok=True)
    jobs = []
    for seed in args.seeds:
        for case, recipe, tier in CASES:
            for mode in ["stream", "waves"]:
                cfg = dict(world="classic", seed=seed, duration=40 if mode == "stream" else 100,
                           warmup=0, speed=3,
                           enemies=(dict(interval=1.5, pack=3, pack_gap=0.15, hp=800, speed_mult=0.5)
                                    if mode == "stream" else dict(mode="waves", **{"from": 12, "break": 0})),
                           towers=[dict(recipe=recipe, at=6, **{"class": "sharpshooter"}, rarity="epic",
                                        passives=[["breaking_point", tier]])])
                for arm in ["A", "B"]:
                    variant = deepcopy(cfg)
                    variant["fracture_arm"] = arm
                    name = f"{case}-{mode}-s{seed}-{arm}"
                    jobs.append((directory, name, variant, False))
                    if seed == args.seeds[0] and arm == "A" and case in ["g3-pure-t5", "g5-threshold-t5"]:
                        jobs.append((directory, name + "-native", variant, True))
                    if seed == args.seeds[0] and mode == "stream" and case == "g3-threshold-t5":
                        jobs.append((directory, name + "-repeat", variant, False))
    manifest = []
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = [pool.submit(execute, *job) for job in jobs]
        for future in as_completed(futures):
            manifest.append(future.result())
            (directory / "manifest.json").write_text(json.dumps(sorted(manifest, key=lambda x: x["name"]), indent=2) + "\n")
    sources = ["scripts/combat.gd", "scripts/towers.gd", "scripts/tower.gd", "scripts/minis.gd",
               "scripts/rune_lib.gd", "data/towers_v1.json", "data/rune_mechanics_v1.json",
               "tools/sandbox.gd", "tools/passive_v2_combat.gd", "tools/passive_v2_sandbox.gd",
               "tools/passive_v2_experiments.py"]
    (directory / "source-hashes.json").write_text(json.dumps({p: hashlib.sha256((ROOT / p).read_bytes()).hexdigest()
                                                           for p in sources}, indent=2) + "\n")
    assert len(manifest) == len(jobs) and all(x["returncode"] == 0 and x["valid_result"] and not x["script_error"] for x in manifest)


if __name__ == "__main__":
    main()
