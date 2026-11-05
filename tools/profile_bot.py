#!/usr/bin/env python3
"""Locked headless campaign policy measurements (no data mutation).

Runs are sequential by default under the shared Godot lock. `--jobs N` (N <= 4) runs N
campaigns at once: slot 1 is the shared lock, slots 2..N are `work/locks/sim_slotK.lock`, so
other agents' Godot work still serialises against slot 1. Results are identical to a
sequential run (each run is its own deterministic process); only wall time changes."""
from __future__ import annotations
import argparse
import json
import os
import re
from pathlib import Path
import subprocess
import queue
import threading
from concurrent.futures import ThreadPoolExecutor

ROOT = Path(__file__).resolve().parents[1]
LOCK = Path('/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock')
PROFILES = ('novice', 'average', 'expert')


def project_output(value: str) -> Path:
    path = Path(value).resolve()
    if not path.is_relative_to(ROOT):
        raise ValueError('Output must remain inside the project')
    return path


MAX_JOBS = 4


def slot_locks(jobs: int) -> list[Path]:
    return [LOCK] + [LOCK.with_name(f'sim_slot{k}.lock') for k in range(2, jobs + 1)]


def command(profile: str, seed: int, output: Path, smoke: bool = False, maps: int = 3, timeout_s: int = 1800, dt: float = 1/60, lock: Path = LOCK) -> list[str]:
    return ['timeout', '--kill-after=10', str(timeout_s + 60), 'flock', str(lock), 'timeout', '--kill-after=10', str(timeout_s),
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
    if result.get('schema', 1) < 2:
        return
    purchases, decisions = result['purchases'], result['decisions']
    for action in purchases:
        if not action.get('reason') or 'logical_wave' not in action:
            raise ValueError('Purchase/order missing policy reason or logical wave')
    purchase_cursor = decision_cursor = 0
    for wave in result['waves']:
        first, end = wave['purchase_range']
        d_first, d_end = wave['decision_range']
        if first != purchase_cursor or d_first != decision_cursor or not (first <= end <= len(purchases)) or not (d_first <= d_end <= len(decisions)):
            raise ValueError('Wave decision/purchase ranges do not partition logs')
        purchase_cursor, decision_cursor = end, d_end
        for action in purchases[first:end]:
            if action['map'] != wave['map'] or action['logical_wave'] != wave['wave']:
                raise ValueError('Wave contains an action from another map/wave')
        for decision in decisions[d_first:d_end]:
            if not decision.get('reason') or decision['map'] != wave['map'] or decision['wave'] != wave['wave']:
                raise ValueError('Decision missing reason or wrong wave')
        for resource in ('mana', 'stones'):
            residual = wave['wallet_start'][resource] + wave['earned'][resource] - wave['spent'][resource] - wave['wallet_end'][resource]
            sink_total = sum(sink[resource] for sink in wave['sinks'].values())
            if abs(residual) > 0.001 or abs(sink_total-wave['spent'][resource]) > 0.001:
                raise ValueError(f'Wave {wave["map"]}/{wave["wave"]}: bad {resource} ledger/sink sum')
    if purchase_cursor != len(purchases) or decision_cursor != len(decisions):
        raise ValueError('Unattributed action/decision after final wave')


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
    parser.add_argument('--seeds', default='3,7,11,19,23')
    parser.add_argument('--profiles', default=','.join(PROFILES))
    parser.add_argument('--maps', type=int, default=3)
    parser.add_argument('--timeout', type=int, help='Engine seconds per run; quick defaults 1200, full 1800')
    parser.add_argument('--dt', type=float, help='Step: 1/60 (acceptance), or research 1/30, 0.05 (=1/20). Default 1/60 in every mode (Phase 1.5). '
                        'Coarse steps match 1/60 only as multi-seed means (tools/dt_equivalence.py); single trajectories differ')
    parser.add_argument('--repeat-check', action='store_true', help='Replay each seed/profile and require identical JSON')
    parser.add_argument('--jobs', type=int, default=1, help=f'Parallel campaigns (1..{MAX_JOBS}); default sequential')
    args = parser.parse_args()
    if args.dt is None:
        args.dt = 1/60
    if not any(abs(args.dt - v) < 1e-9 for v in (1/60, 1/30, 0.05)):
        parser.error('--dt must be 1/60, 1/30 or 0.05')
    timeout_s = args.timeout if args.timeout is not None else (1200 if args.quick else 1800)
    if timeout_s < 16:
        parser.error('--timeout must be at least 16 seconds')
    if not 1 <= args.jobs <= MAX_JOBS:
        parser.error(f'--jobs must be 1..{MAX_JOBS}')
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
    slots: queue.Queue = queue.Queue()
    for lock in slot_locks(args.jobs):
        slots.put(lock)
    lock_write = threading.Lock()

    def run_once(profile: str, seed: int, target: Path) -> None:
        lock = slots.get()
        try:
            with target.with_suffix('.log').open('w') as log:
                run = subprocess.run(command(profile, seed, target, args.smoke, args.maps, timeout_s, args.dt, lock), cwd=ROOT,
                                     stdout=log, stderr=subprocess.STDOUT, timeout=timeout_s + 70, env=env)
        finally:
            slots.put(lock)
        if run.returncode:
            raise RuntimeError(f'{profile}/{seed} failed ({run.returncode}); see {target.with_suffix(".log")}')

    def job(profile: str, seed: int) -> dict:
        target = output / f'{profile}-{seed}.json'
        # A failed rerun must never accept a stale result.
        target.unlink(missing_ok=True)
        run_once(profile, seed, target)
        diag = diagnostics(target.with_suffix('.log'))
        if not target.exists() or diag['fatal']:
            raise RuntimeError(f'{profile}/{seed} failed; see {target.with_suffix(".log")}')
        result = json.loads(target.read_text())
        if not result.get('complete',False): raise RuntimeError(f'Incomplete profile: {target}')
        validate(result)
        if args.repeat_check:
            repeat = target.with_name(target.stem + '-repeat.json')
            repeat.unlink(missing_ok=True)
            run_once(profile, seed, repeat)
            repeat_diag = diagnostics(repeat.with_suffix('.log'))
            if repeat_diag['fatal']:
                raise RuntimeError(f'Script error in repeat {profile}/{seed}: {repeat_diag["fatal"]}')
            if result['stop'] == 'wall_time_cap':
                raise ValueError('Wall-clock-censored results cannot establish deterministic replay')
            if json.loads(repeat.read_text()) != result:
                raise ValueError(f'Non-deterministic result: {profile}/{seed}')
        last = result['waves'][-1]
        row = {'profile': profile, 'seed': seed, 'stop': result['stop'],
               'maps_won':sorted({w['map'] for w in result['waves'] if w['phase']=='travel'}),
               'map': last['map'], 'camp': last['camp'], 'wave': last['wave'],
               'castle_hp': last['castle_hp'], 'earned': result['earned'],
               'spent': result['spent'], 'wallet': result['final_wallet'],
               'path': str(target.relative_to(ROOT)),
               'diagnostics': diag, 'censored': result['stop'] != 'castle_lost'}
        print(f'{profile}/{seed}: {result["stop"]} map {last["map"]} wave {last["wave"]}', flush=True)
        return row

    order = [(profile, seed) for profile in profiles for seed in seeds]
    done: dict = {}
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = {pool.submit(job, p, s): (p, s) for p, s in order}
        for fut, key in futures.items():
            done[key] = fut.result()
            with lock_write:
                # Summary rows keep the sequential profile/seed order whatever finishes first.
                summary['runs'] = [done[k] for k in order if k in done]
                (output / 'summary.json').write_text(json.dumps(summary, indent=2) + '\n')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
