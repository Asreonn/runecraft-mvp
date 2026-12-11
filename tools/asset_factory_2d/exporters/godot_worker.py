"""Run a batch of native render jobs in a single Godot process.

Run with PYTHONPATH=tools python3 -B -m asset_factory_2d.exporters.godot_worker [--dry-run].
Send one JSON job per stdin line. Each stdout line is the corresponding reply.
"""
import argparse
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
from tempfile import mkdtemp
import time

from ..core.errors import ARTIFACTS, ROOT

SCRIPT = "res://tools/asset_factory_2d/godot/render_worker.gd"


class GodotWorker:
    """Context-managed, synchronous client. Calls submit one job at a time."""

    def __init__(self, *, dry_run=False, timeout=30):
        self.dry_run = dry_run
        self.timeout = timeout
        self.process = None
        self._sequence = 0

    def __enter__(self):
        if self.process is not None:
            raise RuntimeError("This worker has already been started")
        directory = ARTIFACTS / "native_worker"
        directory.mkdir(parents=True, exist_ok=True)
        self.directory = Path(mkdtemp(prefix="session-", dir=directory))
        self.log = self.directory / "engine.log"
        self._jobs = self.directory / "jobs.jsonl"
        self._replies = self.directory / "replies.jsonl"
        self._jobs.touch()
        self._replies.touch()
        env = os.environ.copy()
        # Data/config/cache/tmp stay project-local. XDG_RUNTIME_DIR is project-local only for the headless dry run:
        # gamescope cannot create its Wayland socket in a project-local runtime dir on the host (2026-11-29, "Failed to
        # connect to wayland socket"), so GPU runs keep the host's runtime dir — as tests/rendered.sh does.
        keys = ["XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME", "TMPDIR"] + (["XDG_RUNTIME_DIR"] if self.dry_run else [])
        for key in keys:
            path = self.directory / key.lower()
            path.mkdir(mode=0o700)
            env[key] = str(path)
        if self.dry_run:
            # Both processes start in ROOT. The short path fits Wayland's Unix socket address limit.
            runtime = Path(env["XDG_RUNTIME_DIR"]).relative_to(ROOT)
            env["XDG_RUNTIME_DIR"] = str(Path("/proc/self/cwd") / runtime)
        godot = [os.environ.get("GODOT_BIN", "godot"), "--path", str(ROOT), "--audio-driver", "Dummy", "--max-fps", "60",
                 "--script", SCRIPT, "--", str(self._jobs), str(self._replies)]
        if self.dry_run:
            godot.insert(1, "--headless")
            godot.append("--dry-run")
            launch = godot
        else:
            godot[1:1] = ["--rendering-method", "gl_compatibility"]
            launch = ["gamescope", "--backend", "headless", "-w", "1920", "-h", "1080", "--", *godot]
        with self.log.open("wb") as log:
            self.process = subprocess.Popen(["timeout", "--kill-after=5", "900", "nice", "-n", "10", *launch],
                                            cwd=ROOT, env=env, stdin=subprocess.DEVNULL,
                                            stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
        self._reader = self._replies.open("rb")
        return self

    def submit(self, job):
        if self.process is None or self._reader.closed:
            raise RuntimeError("Start the worker with a with block")
        if self.process.poll() is not None:
            raise RuntimeError(f"Godot worker exited ({self.process.returncode}); see {self.log}")
        if not isinstance(job, dict) or "stop" in job:
            raise ValueError("Expected a render job object")
        job = job.copy()
        out = job.get("out")
        if isinstance(out, str) and out:
            path = (ROOT / out.removeprefix("res://")).resolve()
            if not path.is_relative_to(ROOT):
                raise ValueError("Output must stay in the project")
            job["out"] = "res://" + path.relative_to(ROOT).as_posix()
        self._sequence += 1
        job.setdefault("id", self._sequence)
        self._append(job)
        deadline = time.monotonic() + self.timeout
        while time.monotonic() < deadline:
            start = self._reader.tell()
            line = self._reader.readline()
            if line.endswith(b"\n"):
                try:
                    reply = json.loads(line)
                except ValueError as exc:
                    self._terminate()
                    raise RuntimeError(f"Godot worker returned invalid JSON; see {self.log}") from exc
                if not isinstance(reply, dict) or reply.get("id") != job["id"] or type(reply.get("ok")) is not bool:
                    self._terminate()
                    raise RuntimeError(f"Godot worker returned an unexpected reply; see {self.log}")
                return reply
            self._reader.seek(start)
            if self.process.poll() is not None:
                raise RuntimeError(f"Godot worker exited ({self.process.returncode}); see {self.log}")
            time.sleep(0.02)
        self._terminate()
        raise TimeoutError(f"Godot worker job timed out; see {self.log}")

    def _append(self, value):
        with self._jobs.open("ab") as queue:
            queue.write(json.dumps(value, allow_nan=False).encode() + b"\n")

    def __exit__(self, exc_type, _exc, _traceback):
        self._reader.close()
        if self.process.poll() is None:
            try:
                self._append({"stop": True})
                self.process.wait(timeout=1 if exc_type else 5)
            except subprocess.TimeoutExpired:
                pass
            finally:
                if self.process.poll() is None:
                    self._terminate()

    def _terminate(self):
        try:
            os.killpg(self.process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        self.process.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true", help="Use headless Godot and skip image readback")
    args = parser.parse_args()
    try:
        with GodotWorker(dry_run=args.dry_run) as worker:
            status = 0
            for line in sys.stdin:
                try:
                    job = json.loads(line)
                    reply = worker.submit(job)
                except ValueError as exc:
                    reply = {"ok": False, "error": str(exc)}
                if not reply["ok"]:
                    status = 1
                print(json.dumps(reply), flush=True)
            return status
    except (OSError, RuntimeError) as exc:
        print(json.dumps({"ok": False, "error": str(exc)}), flush=True)
        return 1


if __name__ == "__main__":
    sys.exit(main())
