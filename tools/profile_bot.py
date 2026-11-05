#!/usr/bin/env python3
"""Sequential, locked headless campaign policy measurements (no data mutation)."""
from __future__ import annotations
import argparse
import json
import os
import re
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
LOCK = Path('/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock')
PROFILES = ('novice', 'average', 'expert')


def project_output(value: str) -> Path:
    path = Path(value).resolve()
    if not path.is_relative_to(ROOT):
        raise ValueError('Output must remain inside the project')
    return path


def command(profile: str, seed: int, output: Path, smoke: bool = False, maps: int = 3, timeout_s: int = 1800, dt: float = 1/60) -> list[str]:
    return ['timeout', '--kill-after=10', str(timeout_s + 60), 'flock', str(LOCK), 'timeout', '--kill-after=10', str(timeout_s),
            'nice', '-n', '10', os.environ.get('GODOT_BIN', 'godot'), '--headless',
            '--path', str(ROOT), '--log-file', str(output.with_suffix('.engine.log')),
            '--script', 'res://tools/profile_bot.gd', '--', '--profile', profile,
            '--seed', str(seed), '--out', str(output), '--attempts', '2' if smoke else '120',
            '--maps', str(maps), '--wall-seconds', str(max(1, timeout_s - 15)), '--dt', str(dt)]


def validate(result: dict) -> None:
    if not result.get('waves'):
        raise ValueError('No real wave result')
    for resource in ('mana', 'stones'):
        residual = (result['initial_wallet'][resource] + result['earned'][resource]
                    - result['spent'][resource] - result['final_wallet'][resource])
        if abs(residual) > 0.001:
            raise ValueError(f'{resource} accounting residual {residual}')


def diagnostics(path: Path) -> dict:
    lines = path.read_text(errors='replace').splitlines()
    fatal = [line for line in lines if re.search(r'SCRIPT ERROR:|Parse Error:|Failed to load script|BOT_INVALID_PURCHASE', line)]
    return {'fatal': fatal, 'engine_errors': [line for line in lines if line.startswith('ERROR:')],
            'warnings': [line for line in lines if line.startswith('WARNING:')]}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--quick', action='store_true', help='Full campaign horizon, three research profiles')
    mode.add_argument('--full', action='store_true', help='Full campaign horizon; same policy coverage as quick')
    parser.add_argument('--smoke', action='store_true', help='Only two attempts; explicitly censored')
    parser.add_argument('--out', required=True)
    parser.add_argument('--seeds', default='3,7,11')
    parser.add_argument('--profiles', default=','.join(PROFILES))
    parser.add_argument('--maps', type=int, default=3)
    parser.add_argument('--timeout', type=int, help='Engine seconds per run; quick defaults 1200, full 1800')
    parser.add_argument('--dt', type=float, choices=(1/60, 0.05), help='Research step; quick defaults 0.05, full/default/smoke 1/60; trajectories differ')
    parser.add_argument('--repeat-check', action='store_true', help='Replay each seed/profile and require identical JSON')
    args = parser.parse_args()
    if args.dt is None:
        args.dt = 0.05 if args.quick and not args.smoke else 1/60
    timeout_s = args.timeout if args.timeout is not None else (1200 if args.quick else 1800)
    if timeout_s < 16:
        parser.error('--timeout must be at least 16 seconds')
    output = project_output(args.out)
    output.mkdir(parents=True, exist_ok=True)
    (output / 'summary.json').unlink(missing_ok=True)
    seeds = [int(s) for s in args.seeds.split(',')]
    profiles = args.profiles.split(',')
    if any(p not in PROFILES for p in profiles):
        parser.error('Unknown profile')
    summary = {'schema': 1, 'mode': 'smoke' if args.smoke else 'full_campaign',
               'override': os.environ.get('RUNECRAFT_BALANCE_OVERRIDE', ''), 'engine_timeout_seconds': timeout_s,
               'map_limit': args.maps, 'attempt_limit': 2 if args.smoke else 120, 'dt': args.dt, 'runs': []}
    env = os.environ.copy()
    for name,suffix in [('XDG_DATA_HOME','data'),('XDG_CONFIG_HOME','config'),('XDG_CACHE_HOME','cache')]:
        local = output/'userdata'/suffix
        local.mkdir(parents=True,exist_ok=True)
        env[name] = str(local)
    for profile in profiles:
        for seed in seeds:
            target = output / f'{profile}-{seed}.json'
            # A failed rerun must never accept a stale result.
            target.unlink(missing_ok=True)
            with target.with_suffix('.log').open('w') as log:
                run = subprocess.run(command(profile, seed, target, args.smoke, args.maps, timeout_s, args.dt), cwd=ROOT,
                                     stdout=log, stderr=subprocess.STDOUT, timeout=timeout_s + 70, env=env)
            diag = diagnostics(target.with_suffix('.log'))
            if run.returncode or not target.exists() or diag['fatal']:
                raise RuntimeError(f'{profile}/{seed} failed ({run.returncode}); see {target.with_suffix(".log")}')
            result = json.loads(target.read_text())
            if not result.get('complete',False): raise RuntimeError(f'Incomplete profile: {target}')
            validate(result)
            if args.repeat_check:
                repeat = target.with_name(target.stem + '-repeat.json')
                repeat.unlink(missing_ok=True)
                with repeat.with_suffix('.log').open('w') as log:
                    subprocess.run(command(profile, seed, repeat, args.smoke, args.maps, timeout_s, args.dt), cwd=ROOT,
                                   stdout=log, stderr=subprocess.STDOUT, timeout=timeout_s + 70, check=True, env=env)
                repeat_diag = diagnostics(repeat.with_suffix('.log'))
                if repeat_diag['fatal']:
                    raise RuntimeError(f'Script error in repeat {profile}/{seed}: {repeat_diag["fatal"]}')
                if result['stop'] == 'wall_time_cap':
                    raise ValueError('Wall-clock-censored results cannot establish deterministic replay')
                if json.loads(repeat.read_text()) != result:
                    raise ValueError(f'Non-deterministic result: {profile}/{seed}')
            last = result['waves'][-1]
            summary['runs'].append({'profile': profile, 'seed': seed, 'stop': result['stop'],
                                    'maps_won':sorted({w['map'] for w in result['waves'] if w['phase']=='travel'}),
                                    'map': last['map'], 'camp': last['camp'], 'wave': last['wave'],
                                    'castle_hp': last['castle_hp'], 'earned': result['earned'],
                                    'spent': result['spent'], 'wallet': result['final_wallet'],
                                    'path': str(target.relative_to(ROOT)),
                                    'diagnostics': diag, 'censored': result['stop'] != 'castle_lost'})
            (output / 'summary.json').write_text(json.dumps(summary, indent=2) + '\n')
            print(f'{profile}/{seed}: {result["stop"]} map {last["map"]} wave {last["wave"]}', flush=True)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
