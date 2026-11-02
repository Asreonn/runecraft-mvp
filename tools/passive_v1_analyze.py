#!/usr/bin/env python3
"""Validate paired experiment evidence and emit a compact source-backed result table."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
METRICS = ['graft_trigger', 'tick.burn', 'tick.poison', 'tick.bleed', 'freeze',
           'threshold.charge', 'threshold.poison', 'threshold.bleed', 'field.hit',
           'prop.AreaImpact.hit', 'prop.SpawnFragments.hit', 'echo.requested_event',
           'echo.eligible_event', 'icd.blocked_mini', 'icd.blocked_off_carrier']


def analyze(directory):
    manifests = [json.loads(p.read_text()) for p in directory.glob('*manifest.json')]
    entries = [entry for manifest in manifests for entry in manifest]
    assert entries and all(x['returncode'] == 0 and x['valid_result'] and not x['script_error'] for x in entries)
    assert len({x['name'] for x in entries}) == len(entries)
    pairs = []
    for entry in sorted(entries, key=lambda x: x['name']):
        if not entry['name'].endswith('-off'):
            continue
        prefix = entry['name'][:-4]
        arms = [json.loads((directory / (prefix + '-' + arm + '.json')).read_text()) for arm in ['off', 'on']]
        off, on = arms
        a, b = [json.loads(json.dumps(x['experiment'])) for x in arms]
        assert a['towers'][0].pop('passives') == []
        assert len(b['towers'][0].pop('passives')) == 1
        assert a == b, prefix + ': unmatched configuration'
        assert off['measured_s'] == on['measured_s']
        assert off['towers'][0]['rolls'] == on['towers'][0]['rolls']
        assert off['towers'][0]['cell'] == on['towers'][0]['cell']
        row = dict(case=prefix, recipe=a['towers'][0]['recipe'], measured_s=off['measured_s'],
                   damage=[x['damage']['real_total'] for x in arms],
                   kills=[x['enemies']['killed'] for x in arms], leaks=[x['enemies']['leaked'] for x in arms],
                   spawned=[x['enemies']['spawned'] for x in arms], alive_end=[x['enemies']['alive_end'] for x in arms],
                   wave=[x['enemies']['wave_reached'] for x in arms],
                   metrics={key: [x['events'].get(key, 0) for x in arms] for key in METRICS})
        row['damage_change_pct'] = round((row['damage'][1]/row['damage'][0]-1)*100, 2) if row['damage'][0] else None
        pairs.append(row)
    # Independent executions of identical baseline recipes are exact, not just approximately equal DPS.
    repeats = []
    for kind in ['burn', 'poison']:
        for mode in ['stream', 'waves']:
            a = json.loads((directory / f'agony-{kind}-{mode}-off.json').read_text())
            b = json.loads((directory / f'echo-{kind}-{mode}-off.json').read_text())
            assert a == b, 'deterministic baseline replay diverged'
            repeats.append(f'{kind}-{mode}')
    result = dict(valid_runs=len(entries), matched_pairs=len(pairs), deterministic_exact_repeats=repeats, pairs=pairs)
    (directory / 'analysis.json').write_text(json.dumps(result, indent=2)+'\n')
    print(f"PASS: {len(entries)} runs, {len(pairs)} matched pairs, {len(repeats)} exact baseline repeats")
    return result

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--runs', type=Path, default=ROOT/'tests/artifacts/passive-v1')
    analyze(parser.parse_args().runs.resolve())
