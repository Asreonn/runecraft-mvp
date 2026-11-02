#!/usr/bin/env python3
"""Reproducible Godot measurements; all output and process state stays here."""
import argparse, concurrent.futures, hashlib, json, os, pathlib, re, subprocess, time
ROOT = pathlib.Path(__file__).resolve().parents[1]
REPO = ROOT / "repo"
RESULTS = ROOT / "results"
def environment():
    env = os.environ.copy()
    for key, folder in [("XDG_DATA_HOME", "xdg-data"), ("XDG_CONFIG_HOME", "xdg-config"), ("XDG_CACHE_HOME", "xdg-cache"), ("TMPDIR", "scratch")]:
        p = RESULTS / folder
        p.mkdir(parents=True, exist_ok=True)
        env[key] = str(p)
    env["GODOT_SILENCE_ROOT_WARNING"] = "1"
    return env
def execute(cfg):
    (RESULTS / "configs").mkdir(exist_ok=True)
    (RESULTS / "logs").mkdir(exist_ok=True)
    cfg = dict(cfg, output=str(RESULTS / (cfg["id"] + ".json")))
    config_path = RESULTS / "configs" / (cfg["id"] + ".json")
    config_path.write_text(json.dumps(cfg, indent=2) + "\n")
    cmd = ["godot", "--headless", "--fixed-fps", "60", "--path", str(REPO), "--log-file", str(RESULTS / "logs" / (cfg["id"] + ".engine.log")), "--script", str(ROOT / "probes" / "waves.gd"), "--", str(config_path), "--seed", str(cfg["seed"])]
    start = time.time()
    proc = subprocess.run(cmd, env=environment(), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=240)
    (RESULTS / "logs" / (cfg["id"] + ".log")).write_text(proc.stdout)
    known_runtime = [line for line in proc.stdout.splitlines() if re.fullmatch(r'ERROR: Lambda capture at index [0-9]+ was freed\. Passed "null" instead\.', line)]
    errors = [line for line in proc.stdout.splitlines() if line not in known_runtime and re.search(r"SCRIPT ERROR:|Parse Error:|^ERROR:", line) and not re.search(r"Pages in use exist at exit in PagedAllocator:|RID allocations .*were leaked at exit", line)]
    info = {"id": cfg["id"], "command": cmd, "returncode": proc.returncode, "wall_seconds": time.time()-start, "errors": errors, "known_runtime_errors": known_runtime, "completed": "PROBE_DONE " + cfg["id"] + " " in proc.stdout and pathlib.Path(cfg["output"]).exists()}
    (RESULTS / "logs" / (cfg["id"] + ".execution.json")).write_text(json.dumps(info, indent=2))
    if proc.returncode or errors or not info["completed"]:
        raise RuntimeError(json.dumps(info) + "\n" + proc.stdout[-4000:])
    return info
def matrix():
    for seed in [3, 17, 42]:
        for placement in ["front", "middle", "back"]:
            for recipe in ["none", "mana1", "mana3", "mana5"]:
                yield dict(id=f"A_s{seed}_{placement}_{recipe}", section="A", seed=seed, placement=placement, recipe=recipe, count=1, waves=8)
    recipes = {"mana3":"mana3", "two_donors":"fire3{fire_hit:[mana3,mana3]}", "nested_chain":"fire3{fire_hit:[electric3{chain:[mana3]}]}", "fire_trail":"fire4{fire_trail:[mana3]}", "volcano":"volcano3{lava_blob:[mana3]}", "hive":"hive3{beetle_bite:[mana3]}"}
    for seed in [3, 17, 42]:
        for label, recipe in recipes.items():
            for count in [1,2,4,6]:
                yield dict(id=f"B_s{seed}_{label}_n{count}", section="B", seed=seed, placement="front", recipe=recipe, count=count, waves=8)
def main():
    p = argparse.ArgumentParser()
    p.add_argument("--jobs", type=int, default=3)
    p.add_argument("--filter", default="")
    p.add_argument("--force", action="store_true")
    args = p.parse_args()
    commit = subprocess.check_output(["git", "-C", str(REPO), "rev-parse", "HEAD"], text=True).strip()
    assert commit == "5065a12c7e3afd63c90af3e1e395711dc87101c0", commit
    cases = [c for c in matrix() if args.filter in c["id"] and (args.force or not (RESULTS / (c["id"]+".json")).exists())]
    print(f"Running {len(cases)} cases", flush=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for info in pool.map(execute, cases):
            print(info["id"], round(info["wall_seconds"],2), "s", flush=True)
if __name__ == "__main__":
    main()
