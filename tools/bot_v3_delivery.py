#!/usr/bin/env python3
"""Rebuild the requested no-Git source diff and audit protected runtime files."""
import difflib
import hashlib
import json
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT.parent
BASE = WORK / 'repo_base'
EXCLUDED = {'.git', '.godot', '__pycache__'}
PROTECTED = {'scripts', 'data', 'rules', 'ui', 'assets', 'shaders', 'fonts', 'production'}


def inventory(base):
    result = {}
    for directory, dirs, files in os.walk(base):
        relative = Path(directory).relative_to(base)
        dirs[:] = [d for d in dirs if d not in EXCLUDED and not (relative.as_posix() == 'tests' and d == 'artifacts')]
        for name in files:
            p = Path(directory) / name
            if p.suffix == '.uid':
                continue
            key = p.relative_to(base).as_posix()
            content = ('symlink:' + os.readlink(p)).encode() if p.is_symlink() else p.read_bytes()
            result[key] = {'sha256': hashlib.sha256(content).hexdigest(), 'bytes': content, 'symlink': p.is_symlink()}
    return result


def main():
    before, after = inventory(BASE), inventory(ROOT)
    changed = [p for p in sorted(before.keys() | after.keys()) if before.get(p, {}).get('sha256') != after.get(p, {}).get('sha256')]
    protected_changed = [p for p in changed if p.split('/')[0] in PROTECTED]
    if protected_changed:
        raise SystemExit('Unexpected protected changes: ' + repr(protected_changed))
    chunks = []
    for p in changed:
        a, b = before.get(p), after.get(p)
        if (a and a['symlink']) or (b and b['symlink']):
            raise SystemExit('Changed symlink requires manual diff: ' + p)
        old = a['bytes'].decode().splitlines(keepends=True) if a else []
        new = b['bytes'].decode().splitlines(keepends=True) if b else []
        chunks.extend(difflib.unified_diff(old, new, fromfile='a/' + p if a else '/dev/null', tofile='b/' + p if b else '/dev/null'))
    diff = WORK / 'bot_v3.diff'
    diff.write_text(''.join(chunks))
    receipt = {'base_files': len(before), 'repo_files': len(after), 'changed_files': changed,
               'protected_unchanged': not protected_changed,
               'protected_file_count': sum(p.split('/')[0] in PROTECTED for p in before.keys() | after.keys()),
               'diff_sha256': hashlib.sha256(diff.read_bytes()).hexdigest(),
               'base_changed_sources': {p: before[p]['sha256'] for p in changed if p in before},
               'new_changed_sources': {p: after[p]['sha256'] for p in changed if p in after}}
    (WORK / 'runs' / 'source-audit.json').write_text(json.dumps(receipt, indent=2) + '\n')
    print(json.dumps({k: receipt[k] for k in ['changed_files', 'protected_unchanged', 'protected_file_count', 'diff_sha256']}, indent=2))


if __name__ == '__main__':
    main()
