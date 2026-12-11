#!/usr/bin/env python3
"""Bounded real-process matrix; every child has GNU timeout and a recorded PID."""
import argparse
import concurrent.futures
import json
import os
import re
import subprocess
import time

from balance_common import LOCK, ROOT

WORK = ROOT / "tests/artifacts/persona"


def run_one(name, args, script="persona_bot.gd", seconds=180):
    if not re.fullmatch(r"[A-Za-z0-9._-]+", name):
        raise ValueError(f"Invalid run name: {name}")
    runs = WORK / "runs"
    runs.mkdir(parents=True, exist_ok=True)
    out = runs / f"{name}.json"
    out.unlink(missing_ok=True)
    env = dict(os.environ, GODOT_SILENCE_ROOT_WARNING="1")
    for key, folder in [("XDG_DATA_HOME", "xdg-data"), ("XDG_CONFIG_HOME", "xdg-config"), ("XDG_CACHE_HOME", "xdg-cache")]:
        directory = WORK / "userdata" / name / folder
        directory.mkdir(parents=True, exist_ok=True)
        env[key] = str(directory)
    cmd = ["timeout", "--kill-after=10", str(seconds + 1240), "flock", "-w", "1200", str(LOCK),
           "timeout", "--kill-after=10", str(seconds), "nice", "-n", "10",
           env.get("GODOT_BIN", "godot"), "--headless", "--path", str(ROOT),
           "--log-file", str(runs / f"{name}.engine.log"), "--script", f"res://tools/{script}", "--", *map(str,args), "--out", str(out)]
    start = time.monotonic()
    with (runs / f"{name}.log").open("w") as log:
        proc = subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT, cwd=ROOT, env=env)
        receipt = {"pid":proc.pid,"command":cmd,"timeout_seconds":seconds,"started_unix":time.time()}
        (runs / f"{name}.process.json").write_text(json.dumps(receipt, indent=2))
        rc = proc.wait()
    receipt.update(returncode=rc, wall_seconds=time.monotonic()-start)
    text = (runs / f"{name}.log").read_text()
    receipt["script_error"] = any(x in text for x in ["SCRIPT ERROR:","Parse Error:","BOT_INVALID_PURCHASE", "BOT_TIMEOUT"])
    receipt["valid_result"] = False
    if out.exists():
        d = json.loads(out.read_text())
        receipt["valid_result"] = (bool(d.get("waves")) or (script == "crafter_policy_probe.gd" and bool(d.get("checks")) and all(c.get("ok") for c in d["checks"]))) and rc == 0 and not receipt["script_error"]
        receipt["result"] = {k:d.get(k) for k in ["persona","seed","completed","lost_wave","hp","spent"]}
    (runs / f"{name}.process.json").write_text(json.dumps(receipt, indent=2))
    print(name, json.dumps(receipt.get("result",{})), "rc",rc, "valid",receipt["valid_result"],flush=True)
    return receipt


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--personas", nargs="+", default=["simple","builder","crafter","greedy","novice"])
    parser.add_argument("--seeds", nargs="+", type=int, default=[3,17,42])
    parser.add_argument("--jobs", type=int, default=1)
    parser.add_argument("--waves", type=int, default=25)
    parser.add_argument("--world", choices=("classic", "large"), default="classic")
    parser.add_argument("--tag", default="main")
    parser.add_argument("--budget", type=float, default=-1)
    a = parser.parse_args()
    tasks = [(f"{a.tag}-{p}-s{s}",["--world",a.world,"--seed",s,"--persona",p,"--waves",a.waves,"--budget",a.budget]) for p in a.personas for s in a.seeds]
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        results = list(pool.map(lambda task: run_one(*task, script="persona_crafter_v2.gd" if task[1][task[1].index("--persona") + 1] == "crafter_v2" else "persona_bot.gd"), tasks))
    (WORK/"runs"/f"{a.tag}-manifest.json").write_text(json.dumps(results,indent=2))
    return 0 if all(r["valid_result"] for r in results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
