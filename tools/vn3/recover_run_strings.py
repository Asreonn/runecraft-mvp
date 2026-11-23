#!/usr/bin/env python3
"""Read-only recovery of a running RuneCraft game's build strings from process memory (user 2026-11-19: the castle
fell, the game refuses to save a lost run, "can't you take it from RAM?").

Godot 4 Strings are UTF-32 LE in memory. This scans the process's writable memory (read-only access through
/proc/<pid>/mem, never writes) for UTF-32 runs of printable ASCII and keeps the ones that look like game data:
canonical rune recipes (`fire5{burn:[poison3]}`), damage-ledger / combat counter keys (`tower.12`, `src.body.12`,
`r.fire3.burn`), body ids, and anything else containing a known rune id. Output: counts per string, JSON.

Needs ptrace permission: `echo 0 | sudo tee /proc/sys/kernel/yama/ptrace_scope` (set it back to 1 afterwards), or
run this script with sudo.
    python3 tools/vn3/recover_run_strings.py PID [--out tests/artifacts/run_recovery/strings.json]
"""
from __future__ import annotations

import collections
import json
import re
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[2]


def known_ids() -> tuple[set, set]:
    spec = json.loads((PROJECT / "data/rune_mechanics_v1.json").read_text())
    bodies = json.loads((PROJECT / "data/tower_bodies_v2.json").read_text())["bodies"]
    return set(spec["runes"].keys()), set(bodies.keys())


UTF32 = re.compile(rb"(?:[\x20-\x7e]\x00\x00\x00){5,400}")


def scan(pid: int):
    runes, bodies = known_ids()
    rune_alt = "|".join(sorted(runes, key=len, reverse=True))
    recipe = re.compile(rf"^(?:{rune_alt})[1-5](?:\{{.*\}})?$")
    counter = re.compile(r"^(?:tower|src\.body|src\.rune|support|attack|intent\.real\.tower)\.\d+$")
    uid = re.compile(rf"^r(?:\.[a-z_]+\d?)+$")
    hits = collections.Counter()
    regions = 0
    with open(f"/proc/{pid}/maps") as maps, open(f"/proc/{pid}/mem", "rb", 0) as mem:
        for line in maps:
            parts = line.split()
            if "rw" not in parts[1] or (len(parts) > 5 and parts[5].startswith("/dev")):
                continue
            lo, hi = (int(x, 16) for x in parts[0].split("-"))
            if hi - lo > 1 << 31:
                continue
            regions += 1
            pos = lo
            while pos < hi:
                n = min(1 << 24, hi - pos)
                try:
                    mem.seek(pos)
                    buf = mem.read(n)
                except (OSError, ValueError):
                    break
                for m in UTF32.finditer(buf):
                    s = m.group().decode("utf-32-le", "ignore")
                    if recipe.match(s) or counter.match(s) or uid.match(s) or s in bodies:
                        hits[s] += 1
                    elif any(r in s for r in ("{", "[")) and any(r in s for r in runes):
                        hits[s] += 1
                pos += n
    return regions, hits


def main() -> None:
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(2)
    pid = int(sys.argv[1])
    out = PROJECT / "tests/artifacts/run_recovery/strings.json"
    if "--out" in sys.argv:
        out = Path(sys.argv[sys.argv.index("--out") + 1])
    regions, hits = scan(pid)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps({"pid": pid, "regions": regions, "strings": hits.most_common()}, indent=1))
    print(f"{regions} regions, {len(hits)} distinct strings -> {out}")


if __name__ == "__main__":
    main()
