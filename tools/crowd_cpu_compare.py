#!/usr/bin/env python3
"""AP12 replay equality and generous host CPU regression gate (no GPU claim)."""
import argparse
import json
from pathlib import Path

OUTCOME_KEYS = ('build', 'wave', 'speed', 'steps', 'recipes', 'total', 'complete',
                'stats', 'damage', 'membership', 'trace_sha256')

def key(row):
    return row['build'], row['wave'], row['speed']

def outcomes(row):
    return {k: row[k] for k in OUTCOME_KEYS}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('before', type=Path)
    parser.add_argument('after', type=Path)
    parser.add_argument('--out', type=Path)
    parser.add_argument('--allow-subset', action='store_true', help='diagnostic single-build runs only')
    parser.add_argument('--p95-ms', type=float, default=50.0)
    parser.add_argument('--max-ms', type=float, default=150.0)
    args = parser.parse_args()
    baseline = json.loads(args.before.read_text())
    candidate = json.loads(args.after.read_text())
    expected = {key(r): r for r in baseline['rows']}
    actual = {key(r): r for r in candidate['rows']}
    assert len(expected) == len(baseline['rows']), 'duplicate baseline rows'
    assert len(actual) == len(candidate['rows']), 'duplicate candidate rows'
    assert expected.keys() == actual.keys(), 'replay matrix differs or is incomplete'
    if not args.allow_subset:
        config = Path(__file__).resolve().parents[1] / 'docs/sandbox/intent_combos/intent_combos.json'
        builds = ['single', 'area', 'field', 'mixed'] + [r['id'] for r in json.loads(config.read_text())['builds']]
        matrix = {(b, w, s) for b in builds for w in (1, 5, 10, 15, 20, 25) for s in (1, 3)}
        assert actual.keys() == matrix, 'expected all 120 build/wave/speed rows'
    failures = []
    budget_failures = []
    for k, row in actual.items():
        old = expected[k]
        for field in OUTCOME_KEYS:
            if old[field] != row[field]: failures.append([list(k), field])
        assert row['complete'], f'incomplete wave: {k}'
        assert row['stats'].get('kill', 0) + row['stats'].get('leak', 0) == row['total'], k
        timing = row['cpu_after_first_ms']
        if timing['p95'] > args.p95_ms or timing['max'] > args.max_ms:
            budget_failures.append([list(k), timing])
    result = {'rows': len(actual), 'equal_rows': len(actual) - len({tuple(x[0]) for x in failures}),
              'outcome_failures': failures, 'budget_failures': budget_failures,
              'regression_bound_ms': {'p95': args.p95_ms, 'max': args.max_ms},
              'target_3x': {'p95_ms': 14, 'max_ms': 33},
              'target_failures_3x': [[list(k), r['cpu_after_first_ms']] for k, r in actual.items()
                                    if r['speed'] == 3 and (r['cpu_after_first_ms']['p95'] > 14 or r['cpu_after_first_ms']['max'] > 33)]}
    if args.out:
        args.out.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps({k: v for k, v in result.items() if k not in ('outcome_failures', 'budget_failures', 'target_failures_3x')} |
                     {'outcome_failures': len(failures), 'budget_failures': len(budget_failures),
                      'target_failures_3x': len(result['target_failures_3x'])}, ensure_ascii=False))
    return 1 if failures or budget_failures else 0

if __name__ == '__main__':
    raise SystemExit(main())
