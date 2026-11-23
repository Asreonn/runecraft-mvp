"""Create and replay a complete source diff inside the project; never write the base.

Usage: python3 -B tools/agents/vfx_delivery.py --base BASE --out tests/artifacts/DELIVERY
The receipt proves every changed file (including CODEMAP) reconstructs exactly.
"""
import argparse
import difflib
import hashlib
import json
import os
from pathlib import Path
import subprocess

SKIP = {'.git', '.godot', '__pycache__', 'artifacts', 'work', '_build', '.agent-cache'}


def files(root):
    result = {}
    for folder, dirs, names in os.walk(root):
        dirs[:] = sorted(d for d in dirs if d not in SKIP)
        for name in sorted(names):
            path = Path(folder) / name
            if path.suffix == '.import' or path.is_symlink():
                continue
            result[path.relative_to(root).as_posix()] = path
    return result


def build(base, root, out):
    base, root, out = (Path(p).resolve() for p in (base, root, out))
    assert base != root and not base.is_relative_to(root), 'separate untouched base required'
    assert out.is_relative_to(root / 'tests/artifacts'), 'output must stay in project artifacts'
    out.mkdir(parents=True, exist_ok=True)
    original, current = files(base), files(root)
    rows, chunks = [], []
    replay = out / 'replay'
    replay.mkdir(exist_ok=True)
    assert not any(replay.iterdir()), 'use a fresh output folder for an independent replay'
    for name in sorted(original.keys() | current.keys()):
        old = original[name].read_bytes() if name in original else b''
        new = current[name].read_bytes() if name in current else b''
        if old == new:
            continue
        assert b'\0' not in old + new, f'binary change requires separate delivery: {name}'
        for line in difflib.unified_diff(old.decode().splitlines(keepends=True),
                      new.decode().splitlines(keepends=True), fromfile='a/' + name,
                      tofile='b/' + name):
            chunks.append(line if line.endswith('\n') else line + '\n' + chr(92) + ' No newline at end of file\n')
        if name in original:
            target = replay / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(old)
        rows.append(dict(file=name, before=hashlib.sha256(old).hexdigest(),
                         after=hashlib.sha256(new).hexdigest(), removed=name not in current))
    patch = out / 'vfx_rebuild.diff'
    patch.write_text(''.join(chunks))
    run = subprocess.run(['patch', '--batch', '--fuzz=0', '-E', '-p1', '-d', str(replay), '-i', str(patch)],
                         capture_output=True, text=True, timeout=60)
    (out / 'patch.log').write_text(run.stdout + run.stderr)
    assert run.returncode == 0, f'patch replay failed: {run.returncode}'
    for row in rows:
        target = replay / row['file']
        data = target.read_bytes() if target.exists() else b''
        row['replay_equal'] = hashlib.sha256(data).hexdigest() == row['after']
        assert row['replay_equal'], row['file']
    assert any(r['file'] == 'docs/CODEMAP.md' for r in rows), 'CODEMAP must be in this delivery'
    receipt = dict(changed_files=len(rows), replay_equal=sum(r['replay_equal'] for r in rows),
                   patch_sha256=hashlib.sha256(patch.read_bytes()).hexdigest(), files=rows, ok=True)
    (out / 'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
    print(json.dumps({k: v for k, v in receipt.items() if k != 'files'}))
    return receipt


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--base', type=Path, required=True)
    parser.add_argument('--out', type=Path, required=True)
    args = parser.parse_args()
    build(args.base, Path(__file__).resolve().parents[2], args.out)
