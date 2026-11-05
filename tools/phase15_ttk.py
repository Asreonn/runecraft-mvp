#!/usr/bin/env python3
"""Phase 1.5 first-target terminal measurements; 20s classification on the same trajectory."""
import argparse
import itertools
import json
import sys
from balance_combat import ROOT, run_probe, write_csv
sys.path.insert(0, str(ROOT / 'rules/python'))
from data_override import load_data



def summarize(rows):
    if not rows:
        raise ValueError('No terminal measurements')
    for row in rows:
        reason = row['terminal_reason']
        if reason not in ('killed','leaked','time_guard'):
            raise ValueError('Unknown terminal reason')
        if (reason == 'killed') != (row['ttk_measured_s'] is not None):
            raise ValueError('Failed kills must have null TTK; actual kills require observed TTK')
        if bool(row['failed_kill']) != (reason != 'killed'):
            raise ValueError('Every nonkill must be retained as failed kill')
        if reason == 'killed' and (row['ttk_measured_s'] > row['elapsed_s'] + .051 or row['ttk_measured_s'] <= 0):
            raise ValueError('Kill outside measured observation')
    n = len(rows)
    return dict(rows=n,killed=sum(r['terminal_reason']=='killed' for r in rows),
                failed_kills=sum(r['failed_kill'] for r in rows),
                leaked=sum(r['terminal_reason']=='leaked' for r in rows),
                time_censored_before=sum(r['status_at_20s']=='time_censored' for r in rows),
                time_censored_after=sum(r['unresolved_time_censored'] for r in rows),
                null_ttk_before=sum(r['ttk_null_at_20s'] for r in rows),
                null_ttk_after=sum(r['ttk_measured_s'] is None for r in rows),
                time_censored_share_before=sum(r['status_at_20s']=='time_censored' for r in rows)/n,
                time_censored_share_after=sum(r['unresolved_time_censored'] for r in rows)/n,
                newly_resolved_kills=sum(r['terminal_reason']=='killed' and r['ttk_null_at_20s'] for r in rows))


def main():
    p = argparse.ArgumentParser(description=__doc__)
    mode = p.add_mutually_exclusive_group()
    mode.add_argument('--quick', action='store_true')
    mode.add_argument('--full', action='store_true')
    p.add_argument('--out', required=True)
    p.add_argument('--limit', type=int, default=0)
    p.add_argument('--slice-start', type=int, default=0)
    p.add_argument('--seconds', type=float, default=1200)
    p.add_argument('--timeout', type=int, default=1200)
    args = p.parse_args()
    if args.seconds <= 0 or args.limit < 0 or args.timeout <= 0:
        p.error('seconds/timeout must be positive and limit nonnegative')
    spec = load_data(ROOT / 'data/rune_mechanics_v1.json')
    classes = list(load_data(ROOT / 'data/towers_v1.json')['classes'])
    axes = dict(rune=list(spec['runes']), grade=list(range(1, 6)), tower_class=classes,
                wave=[1, 5, 10, 15, 20, 25], map_index=[1, 2, 3], kind=['normal', 'brute', 'boss'],
                formation=['single', 'crowd'])
    cases = []
    for i, (rune, grade, cls) in enumerate(itertools.product(axes['rune'], axes['grade'], classes)):
        # Full repeats six bands per rune/grade/class; quick takes one rotating band.
        for band in (range(6) if args.full else [i % 6]):
            for formation in axes['formation']:
                cases.append(dict(rune=rune, grade=grade, tower_class=cls,
                                  wave=axes['wave'][band], map_index=1 + (i + band) % 3,
                                  kind=axes['kind'][(i // 3 + band) % 3], formation=formation))
    count = len(cases)
    cases = cases[args.slice_start:]
    if args.limit:
        cases = cases[:args.limit]
    manifest = dict(cases=cases, seconds=args.seconds, metadata=dict(
        mode='full' if args.full else 'quick', axes=axes, planned_rows=count,
        selected_rows=len(cases), full_cartesian_rows=__import__('math').prod(map(len, axes.values())),
        coverage='bounded stratified sample; full covers every rune/grade/class at six wave bands, paired single/crowd; map and enemy kind rotate; unsampled Cartesian cells are not measured'))
    value = run_probe('tools/phase15_ttk.gd', manifest, args.out, 'metrics', args.timeout)
    value['summary'] = summarize(value['rows'])
    (__import__('pathlib').Path(args.out) / 'metrics.json').write_text(json.dumps(value, indent=2))
    write_csv(value['rows'], __import__('pathlib').Path(args.out) / 'metrics.csv')
    print(json.dumps(value['metadata'], ensure_ascii=False))


if __name__ == '__main__':
    main()
