#!/usr/bin/env python3
"""One final A/B sandbox batch; a shadow project keeps the baseline read-only.

Usage: python3 tools/summon_decay_bench.py --baseline ../repo_base
Each recipe runs once per revision, independently, with identical stream/seed.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
LOCK = Path('/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock')
RECIPES = ('golem5', 'hive5', 'electric5{chain:[golem5:golem_punch]}')


def run(project, recipe, out):
    experiment = dict(world='classic', seed=3, duration=60, warmup=8, speed=1,
                      enemies=dict(interval=.35, kinds=['normal'], hp=1500, speed_mult=1.0),
                      towers=[dict(recipe=recipe, at=6.0)])
    # tools/sandbox.sh validates real combat output and rejects diagnostic errors.
    inp = out.with_suffix('.input.json')
    inp.write_text(json.dumps(experiment, indent=2) + '\n')
    command = ['timeout', '--kill-after=10', '1500', 'flock', '-w', '1200', str(LOCK),
               'timeout', '--kill-after=5', '240', 'nice', '-n', '10',
               'bash', 'tools/sandbox.sh', str(inp), str(out)]
    with out.with_suffix('.log').open('w') as log:
        subprocess.run(command, cwd=project, stdout=log, stderr=subprocess.STDOUT,
                       check=True, timeout=1515)
    data = json.loads(out.read_text())
    assert data['measured_s'] > 0 and data['damage']['real_total'] > 0
    return dict(real_dps=data['damage']['real_dps'], real_total=data['damage']['real_total'],
                measured_s=data['measured_s'], enemies=data['enemies'], events=data['events'],
                path=str(out.relative_to(ROOT)))


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--baseline', type=Path, required=True)
    ap.add_argument('--out', type=Path, default=ROOT / 'tests/artifacts/summon_decay/bench')
    args = ap.parse_args()
    out = args.out.resolve()
    if not out.is_relative_to(ROOT):
        ap.error('outputs must stay in the project')
    out.mkdir(parents=True, exist_ok=True)
    shadow = out / 'baseline_project'
    shadow.mkdir(exist_ok=False)
    # All writable script/data trees are real copies. Art/resources are the identical
    # current-project files. No engine process ever opens repo_base as its project.
    for src in ROOT.iterdir():
        if src.name in ('.git', '.godot', 'scripts', 'data', 'tests', 'work'):
            continue
        (shadow / src.name).symlink_to(src, target_is_directory=src.is_dir())
    for directory in ('scripts', 'data'):
        shutil.copytree(args.baseline.resolve() / directory, shadow / directory,
                        ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
    (shadow / 'tests/artifacts').mkdir(parents=True)
    if (ROOT / '.godot').is_dir():
        shutil.copytree(ROOT / '.godot', shadow / '.godot')
    baseline_out = shadow / 'tests/artifacts'
    summary = dict(protocol=dict(seed=3, duration=60, warmup=8, speed=1,
                                interval=.35, hp=1500, independent_towers=True), cases=[])
    for i, recipe in enumerate(RECIPES):
        before = run(shadow, recipe, baseline_out / f'{i}-before.json')
        after = run(ROOT, recipe, out / f'{i}-after.json')
        summary['cases'].append(dict(recipe=recipe, before=before, after=after,
                                    delta_percent=100 * (after['real_dps'] / before['real_dps'] - 1)))
        print(f"{recipe}: {before['real_dps']:.2f} -> {after['real_dps']:.2f} real DPS", flush=True)
    summary['sources'] = {}
    for rel in ('scripts/tower.gd', 'scripts/minis.gd', 'scripts/golem_defense.gd',
                'scripts/summon_runtime.gd', 'data/rune_mechanics_v1.json'):
        summary['sources'][rel] = {name: hashlib.sha256((root / rel).read_bytes()).hexdigest()
                                   for name, root in [('before', shadow), ('after', ROOT)]}
    (out / 'summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2) + '\n')


if __name__ == '__main__':
    main()
