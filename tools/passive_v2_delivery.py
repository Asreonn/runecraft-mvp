#!/usr/bin/env python3
"""Create a complete non-git diff and assert that all shipped files remain byte-identical."""
import argparse
import difflib
import hashlib
import json
import os
from pathlib import Path


def inventory(root):
    found = {}
    for current, dirs, files in os.walk(root, followlinks=False):
        relative = Path(current).relative_to(root)
        dirs[:] = sorted(d for d in dirs if d not in {".git", ".godot", "__pycache__"}
                         and (relative / d).as_posix() != "tests/artifacts")
        for name in [*files, *(d for d in dirs if (Path(current) / d).is_symlink())]:
            p = Path(current) / name
            key = (relative / name).as_posix()
            if name.endswith(".uid"):
                continue
            found[key] = ("symlink", os.readlink(p).encode()) if p.is_symlink() else ("file", p.read_bytes())
    return found


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", type=Path, required=True)
    ap.add_argument("--candidate", type=Path, required=True)
    ap.add_argument("--patch", type=Path, required=True)
    ap.add_argument("--receipt", type=Path, required=True)
    args = ap.parse_args()
    base, candidate = inventory(args.base), inventory(args.candidate)
    changed = sorted(key for key in base.keys() | candidate.keys() if base.get(key) != candidate.get(key))
    assert changed and all(key.startswith(("tools/", "tests/")) for key in changed), changed
    chunks = []
    rows = []
    for key in changed:
        a, b = base.get(key, ("file", b"")), candidate.get(key, ("file", b""))
        assert a[0] == b[0] == "file", key
        chunks.extend(difflib.unified_diff(a[1].decode().splitlines(keepends=True), b[1].decode().splitlines(keepends=True),
                                          fromfile="repo_base/" + key if key in base else "/dev/null",
                                          tofile="repo/" + key if key in candidate else "/dev/null"))
        rows.append(dict(path=key, status="added" if key not in base else "modified",
                         sha256=hashlib.sha256(b[1]).hexdigest(), bytes=len(b[1])))
    patch = "".join(chunks)
    args.patch.write_text(patch)
    contracts = ["scripts/combat.gd", "scripts/towers.gd", "scripts/tower.gd", "scripts/minis.gd",
                 "data/towers_v1.json", "data/rune_mechanics_v1.json", "docs/DECISIONS.md", "TODO.md"]
    assert all(base[key] == candidate[key] for key in contracts)
    g5 = json.loads(candidate["data/rune_mechanics_v1.json"][1])["runes"]["poison"]["grades"]["5"]["max_stacks"]
    receipt = dict(compared_base_entries=len(base), compared_candidate_entries=len(candidate),
                   unchanged_existing_entries=sum(base.get(key) == candidate.get(key) for key in base),
                   changed=rows, shipped_behavior_unchanged=True,
                   existing_g5_spec_max_stacks=g5,
                   contract_sha256={key: hashlib.sha256(candidate[key][1]).hexdigest() for key in contracts},
                   patch_sha256=hashlib.sha256(patch.encode()).hexdigest(),
                   exclusions=[".git", ".godot", "tests/artifacts", "*.uid", "__pycache__"])
    args.receipt.write_text(json.dumps(receipt, indent=2) + "\n")
    print(f"PASS: {len(changed)} tools/tests files; {receipt['unchanged_existing_entries']} existing entries unchanged")


if __name__ == "__main__":
    main()
