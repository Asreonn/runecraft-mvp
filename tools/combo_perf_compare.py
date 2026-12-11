#!/usr/bin/env python3
"""Compare deterministic sandbox outputs or equal-frame capture directories; fail on lost evidence."""
import argparse
import json
from pathlib import Path


def compare(before: Path, after: Path, images: bool) -> dict:
    if images:
        import numpy as np
        from PIL import Image
        left = {p.name for p in before.glob('*.png')}
        right = {p.name for p in after.glob('*.png')}
        if not left or left != right:
            raise ValueError(f'Capture names differ or empty: {sorted(left)} vs {sorted(right)}')
        rows = []
        for name in sorted(left):
            a = np.asarray(Image.open(before / name).convert('RGB')).astype('float64')
            b = np.asarray(Image.open(after / name).convert('RGB')).astype('float64')
            if a.shape != b.shape:
                raise ValueError(f'{name}: different image sizes')
            delta = np.abs(a - b)
            rows.append({'file': name, 'mean_delta_255': float(delta.mean()),
                         'max_delta_255': float(delta.max()), 'changed_fraction': float((delta.max(axis=2) > 0).mean()),
                         'passed': bool(delta.mean() < 2.0)})
        return {'passed': all(r['passed'] for r in rows), 'images': rows}
    a = json.loads(before.read_text())
    b = json.loads(after.read_text())
    # Compare the entire real sandbox result, not just a rounded DPS figure.
    keys = sorted(set(a) | set(b))
    differences = [key for key in keys if a.get(key) != b.get(key)]
    return {'passed': not differences, 'compared_keys': keys, 'different_keys': differences,
            'before': str(before), 'after': str(after), 'damage': a.get('damage'),
            'enemies': a.get('enemies'), 'event_keys': len(a.get('events', {}))}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('before', type=Path)
    parser.add_argument('after', type=Path)
    parser.add_argument('--images', action='store_true')
    parser.add_argument('--out', type=Path, required=True)
    args = parser.parse_args()
    artifact_root = Path(__file__).resolve().parents[1] / 'tests' / 'artifacts'
    if not args.out.resolve().is_relative_to(artifact_root):
        parser.error('Output must stay in this project under tests/artifacts')
    result = compare(args.before, args.after, args.images)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result))
    raise SystemExit(0 if result['passed'] else 1)


if __name__ == '__main__':
    main()
