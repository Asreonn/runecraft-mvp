#!/usr/bin/env python3
"""Run all project acceptance gates, retaining failures and concrete timeout PIDs."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
COMMANDS = [
    ("godot", 240, ["bash", "tests/run.sh"]),
    ("python", 240, ["bash", "tests/python/run.sh"]),
    ("rendered", 300, ["bash", "tests/rendered.sh"]),
    ("sandbox", 120, ["bash", "tools/sandbox.sh", "docs/sandbox/user_combo.json", "tests/artifacts/sandbox-smoke.json"]),
    ("import", 120, ["bash", "tools/import_check.sh"]),
    ("layout", 60, ["python3", "tools/verify_layout.py"]),
]


def main():
    directory = ROOT.parent / "runs/acceptance"
    directory.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1", GODOT_SILENCE_ROOT_WARNING="1")
    for kind in ["DATA", "CONFIG", "CACHE"]:
        p = ROOT / "tests/artifacts" / ("xdg-" + kind.lower())
        p.mkdir(parents=True, exist_ok=True)
        env["XDG_" + kind + "_HOME"] = str(p)
    temp = ROOT / "tests/artifacts/tmp"
    temp.mkdir(parents=True, exist_ok=True)
    env["TMPDIR"] = str(temp)
    receipt = []
    for name, limit, command in COMMANDS:
        start = time.monotonic()
        with (directory / (name + ".log")).open("w") as output:
            proc = subprocess.Popen(["timeout", "--kill-after=5", str(limit), *command],
                                    cwd=ROOT, env=env, stdout=output, stderr=subprocess.STDOUT)
            pid = proc.pid
            rc = proc.wait()
        receipt.append(dict(name=name, command=command, pid=pid, timeout_seconds=limit,
                            returncode=rc, wall_seconds=round(time.monotonic() - start, 3)))
        (directory / "manifest.json").write_text(json.dumps(receipt, indent=2) + "\n")
        print(name, rc, flush=True)
    for name in ["sandbox-smoke.json", "layout.json", "passive-v2-controlled.json", "ui-1920x1080.log", "import.log"]:
        path = ROOT / "tests/artifacts" / name
        if path.is_file():
            shutil.copy2(path, directory / name)


if __name__ == "__main__":
    main()
