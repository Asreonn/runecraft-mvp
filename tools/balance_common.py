"""Shared read-only data/engine helpers for balance measurements."""
from __future__ import annotations
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "rules/python"))
from data_override import load_data, patches, deep_merge

LOCK = Path("/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock")


def output_dir(value):
    path = Path(value).resolve()
    if not path.is_relative_to(ROOT):
        raise ValueError("All output must stay inside the project")
    path.mkdir(parents=True, exist_ok=True)
    return path


def fingerprints():
    return {p.relative_to(ROOT).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in sorted((ROOT / "data").glob("*.json"))}


def run_godot(script, output, timeout=180):
    output = Path(output).resolve()
    output_dir(output.parent)
    output.unlink(missing_ok=True)
    logs = output_dir(ROOT / 'tests/artifacts/balance-runtime' / hashlib.sha256(str(output).encode()).hexdigest()[:12])
    console_log = logs / (output.stem + '.log')
    engine_log = logs / (output.stem + '.engine.log')
    env = os.environ.copy()
    for name, suffix in (("XDG_DATA_HOME", "data"), ("XDG_CONFIG_HOME", "config"), ("XDG_CACHE_HOME", "cache")):
        directory = output_dir(ROOT / "tests/artifacts/balance-userdata" / suffix)
        env[name] = str(directory)
    # Queueing for another authorized job is separate from engine execution.
    lock_wait = int(env.get("RUNECRAFT_BALANCE_LOCK_WAIT", "1200"))
    command = ["timeout", "--kill-after=10", str(timeout + lock_wait + 15), "flock", "-w", str(lock_wait), str(LOCK),
               "timeout", "--kill-after=5", str(timeout), "nice", "-n", "10",
               env.get("GODOT_BIN", "godot"), "--headless", "--path", str(ROOT),
               "--log-file", str(engine_log), "--script", "res://" + script,
               "--", "--out", str(output)]
    with console_log.open("w") as log:
        completed = subprocess.run(command, cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT,
                                   timeout=timeout + lock_wait + 30)
    diagnostic = console_log.read_text()
    if completed.returncode or any(s in diagnostic for s in ("SCRIPT ERROR:", "Parse Error:", "Failed to load")):
        raise RuntimeError(f"Godot measurement failed ({completed.returncode}): {console_log}")
    return json.loads(output.read_text())
