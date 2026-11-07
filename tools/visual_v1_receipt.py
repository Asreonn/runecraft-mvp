#!/usr/bin/env python3
"""Read-only source/asset comparison against a task baseline; no VCS dependency."""
import argparse
import difflib
import hashlib
import json
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKIP = {'.git', '.godot', '__pycache__', 'node_modules', '.agents', '.codex', '.aws'}
PROTECTED = ('data/', 'assets/', 'fonts/', 'production/')


def inventory(root):
    result = {}
    for directory, dirs, files in os.walk(root):
        relative = Path(directory).relative_to(root)
        dirs[:] = sorted(d for d in dirs if d not in SKIP and
                         not (relative == Path('.') and d in {'work', '_build'}) and
                         not (relative == Path('tests') and d == 'artifacts'))
        for filename in sorted(files):
            path = Path(directory) / filename
            if path.is_symlink():
                result[path.relative_to(root).as_posix()] = os.readlink(path).encode()
            else:
                result[path.relative_to(root).as_posix()] = path.read_bytes()
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--base', type=Path, required=True)
    parser.add_argument('--patch', type=Path, required=True)
    args = parser.parse_args()
    before, after = inventory(args.base), inventory(ROOT)
    changed = sorted(k for k in before.keys() | after.keys() if before.get(k) != after.get(k))
    protected = sorted(k for k in before.keys() | after.keys() if k.startswith(PROTECTED))
    unexpected = sorted(set(changed) & set(protected))
    receipt = {'changed': changed, 'protected_files_checked': len(protected),
               'protected_changes': unexpected, 'files': {}}
    patch = []
    for name in changed:
        old, new = before.get(name, b''), after.get(name, b'')
        receipt['files'][name] = {
            'before_sha256': hashlib.sha256(old).hexdigest() if name in before else None,
            'after_sha256': hashlib.sha256(new).hexdigest() if name in after else None}
        try:
            patch.extend(difflib.unified_diff(old.decode().splitlines(keepends=True),
                                            new.decode().splitlines(keepends=True),
                                            fromfile='a/' + name, tofile='b/' + name))
        except UnicodeDecodeError:
            patch.append(f'Binary files a/{name} and b/{name} differ\n')
    output = ROOT / 'tests/artifacts/visual_v1/source-receipt.json'
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(receipt, indent=2) + '\n')
    args.patch.write_text(''.join(patch))
    print(json.dumps({'changed_files': len(changed), 'protected_checked': len(protected),
                      'protected_changes': unexpected, 'patch': str(args.patch)}))
    return 1 if unexpected else 0


if __name__ == '__main__':
    raise SystemExit(main())
