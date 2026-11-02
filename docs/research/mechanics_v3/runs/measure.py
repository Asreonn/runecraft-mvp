#!/usr/bin/env python3
"""Run the seven fixed mechanics-v3 sandbox cases against a project copy."""
import json
import shutil
import subprocess
import sys
from pathlib import Path

TASK_ROOT = Path(__file__).resolve().parents[1]
INPUTS = TASK_ROOT / "inputs"
CASES = ("C17", "C19", "C23", "C31", "C40", "C41", "C45")


def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: python3 runs/measure.py RUNTIME_PROJECT OUTPUT_DIR")
    runtime = Path(sys.argv[1]).resolve()
    evidence = Path(sys.argv[2]).resolve()
    if not (runtime / "tools/sandbox.sh").is_file():
        raise SystemExit(f"sandbox runtime missing: {runtime}")
    evidence.mkdir(parents=True, exist_ok=True)
    outdir = runtime / "tests/artifacts/mechanics_v3"
    outdir.mkdir(parents=True, exist_ok=True)
    for cid in CASES:
        result = outdir / f"{cid}.out.json"
        log = runtime / "tests/artifacts/sandbox-engine.log"
        subprocess.run(["bash", str(runtime / "tools/sandbox.sh"), str(INPUTS / f"{cid}.json"), str(result)], cwd=runtime, check=True)
        if not result.is_file():
            raise SystemExit(f"missing sandbox output: {result}")
        # Preserve per-case runner diagnostics despite sandbox.sh's shared log.
        shutil.copy2(result, evidence / f"{cid}.out.json")
        shutil.copy2(log, evidence / f"{cid}.log")
        d = json.loads(result.read_text())
        events = d.get("events", {})
        enemies = d.get("enemies", {})
        print(f"{cid}: spawned={enemies.get('spawned')} killed={enemies.get('killed')} leaked={enemies.get('leaked')} real_dps={d.get('damage', {}).get('real_dps')} events={events}")


if __name__ == "__main__":
    main()
