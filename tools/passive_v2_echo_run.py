#!/usr/bin/env python3
"""Finite read-only Echo probe with a tracked bg.sh process and retained receipts."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--out-dir', type=Path, default=ROOT.parent / 'runs/echo')
    args = parser.parse_args()
    out = args.out_dir.resolve()
    out.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    for name in ('DATA', 'CONFIG', 'CACHE'):
        target = out / ('xdg-' + name.lower())
        target.mkdir(exist_ok=True)
        env['XDG_' + name + '_HOME'] = str(target)
    name = 'passive-v2-echo-' + str(os.getpid())
    engine_command = [os.environ.get('GODOT_BIN', 'godot'), '--headless', '--path', str(ROOT),
                      '--log-file', str(out / 'engine.log'), '--script',
                      'res://tools/passive_v2_echo.gd', '--', '--out=' + str(out / 'controlled.json')]
    start = time.monotonic()
    started = subprocess.run(['bash', str(ROOT / 'tools/bg.sh'), 'start', name, '90', '--',
                              *engine_command], cwd=ROOT, env=env, text=True,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=10)
    assert started.returncode == 0, started.stdout
    bg = ROOT / 'tests/artifacts/bg'
    pid = int((bg / (name + '.pid')).read_text())
    waited = subprocess.run(['bash', str(ROOT / 'tools/bg.sh'), 'wait', name, '95'],
                            cwd=ROOT, text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, timeout=100)
    shutil.copyfile(bg / (name + '.log'), out / 'run.log')
    result = json.loads((out / 'controlled.json').read_text())
    log = (out / 'run.log').read_text()
    errors = [line for line in log.splitlines()
              if 'SCRIPT ERROR:' in line or 'Parse Error:' in line or line.startswith('FAIL ')]
    files = ['tools/passive_v2_echo.gd', 'scripts/combat.gd', 'scripts/tower.gd',
             'scripts/towers.gd', 'scripts/minis.gd', 'data/towers_v1.json',
             'data/rune_mechanics_v1.json']
    receipt = {'command': engine_command, 'timeout_seconds': 90, 'tracked_bg_pid': pid,
               'start': started.stdout, 'wait': waited.stdout, 'returncode': waited.returncode,
               'wall_seconds': round(time.monotonic() - start, 3), 'errors': errors,
               'checks': result['checks'], 'passed': result['passed'], 'rows': len(result['rows']),
               'renderer_shutdown_lines': [line for line in log.splitlines()
                                           if line.startswith(('ERROR:', 'WARNING:'))],
               'source_sha256': {name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest()
                                 for name in files}}
    (out / 'manifest.json').write_text(json.dumps(receipt, indent=2) + '\n')
    assert waited.returncode == 0 and not errors and result['checks'] == result['passed']
    print(f"PASS: {result['passed']}/{result['checks']} checks, {len(result['rows'])} observation rows; PID {pid}")


if __name__ == '__main__':
    main()
