#!/usr/bin/env python3
"""Merge novice, average and expert profile outputs into a unified summary.json."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROFILES_DIR = ROOT / 'tests/artifacts/balance_v15/profiles'
PROFILES = ('novice', 'average', 'expert')
SEEDS = (3, 7, 11, 19, 23)

def merge():
    summary = {
        'schema': 1,
        'mode': 'full_campaign',
        'override': '',
        'engine_timeout_seconds': 1800,
        'map_limit': 3,
        'attempt_limit': 120,
        'dt': 1/60,
        'runs': []
    }
    for profile in PROFILES:
        for seed in SEEDS:
            json_path = PROFILES_DIR / f'{profile}-{seed}.json'
            if not json_path.exists():
                print(f'Skipping missing {json_path.name}')
                continue
            data = json.loads(json_path.read_text())
            last = data['waves'][-1]
            maps_won = sorted({w['map'] for w in data['waves'] if w['phase'] == 'travel'})
            log_path = json_path.with_suffix('.log')
            fatal = []
            if log_path.exists():
                for line in log_path.read_text(errors='replace').splitlines():
                    if any(x in line for x in ('SCRIPT ERROR:', 'Parse Error:', 'Failed to load script', 'BOT_INVALID_PURCHASE')):
                        fatal.append(line)
            diag = {'fatal': fatal, 'engine_errors': [], 'warnings': []}
            summary['runs'].append({
                'profile': profile,
                'seed': seed,
                'stop': data['stop'],
                'maps_won': maps_won,
                'map': last['map'],
                'camp': last['camp'],
                'wave': last['wave'],
                'castle_hp': last['castle_hp'],
                'earned': data['earned'],
                'spent': data['spent'],
                'wallet': data['final_wallet'],
                'path': str(json_path.relative_to(ROOT)),
                'diagnostics': diag,
                'censored': data['stop'] != 'castle_lost'
            })
    out_file = PROFILES_DIR / 'summary.json'
    out_file.write_text(json.dumps(summary, indent=2) + '\n')
    print(f'Successfully merged {len(summary["runs"])} runs into {out_file}')

if __name__ == '__main__':
    merge()
