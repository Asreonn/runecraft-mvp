#!/usr/bin/env python3
"""Step-size equivalence probe: the same real-wave sandbox fights at 1/60, 1/30 and 1/20 s.

Each experiment runs tools/sandbox.gd (the real game, castle never falls, no economy) with
`--fixed-fps F` and speed 1, so the simulation step is exactly 1/F. Totals per step are
compared to the 1/60 run. A step size is only usable for research when damage, kills and
leaks stay inside the stated tolerance on every experiment.

  python3 tools/dt_equivalence.py --out tests/artifacts/dt_equivalence/now.json
  python3 tools/dt_equivalence.py --root work/dt_probe/repo_old --out tests/artifacts/dt_equivalence/old.json
"""
from __future__ import annotations
import argparse, json, os, subprocess, sys, time
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1]
LOCK = PROJECT / 'work/locks/godot.lock'
FPS = (60, 30, 20)

def tower(recipe, at, **kw):
    return {'recipe': recipe, 'at': at, **kw}

EXPERIMENTS = {
    # Every projectile/beam class shape, plain runes.
    'shapes_w16': {'from': 16, 'duration': 150, 'towers': [
        tower('fire3', -6), tower('ice3', -8, **{'class': 'volley'}), tower('electric3', -10, **{'class': 'nova'}),
        tower('light3', -12, **{'class': 'focus'}), tower('stone3', -14, **{'class': 'siege'}),
        tower('poison3', -16, **{'class': 'trapper'})]},
    # Summons, ground fields and movement damage.
    'summons_w16': {'from': 16, 'duration': 150, 'towers': [
        tower('meteor3', -6), tower('volcano3', -8), tower('golem3', -10), tower('hive3', -12),
        tower('fire5', -14), tower('blood3', -16)]},
    # Deep grafts and late waves (freeze, chains, shards).
    'deep_w24': {'from': 24, 'duration': 150, 'towers': [
        tower('ice5{ice_shards:[electric3{chain:[ice3]}]}', -6), tower('fire5', -9),
        tower('volcano5', -12), tower('electric5', -15), tower('water4', -18)]},
}

def run_one(root: Path, name: str, cfg: dict, fps: int, outdir: Path, seed: int = 3) -> dict:
    exp = {'world': 'large', 'seed': seed, 'duration': cfg['duration'], 'warmup': 0, 'speed': 1,
           'enemies': {'mode': 'waves', 'from': cfg['from'], 'break': 3}, 'towers': cfg['towers']}
    exp_path = outdir / f'{name}.s{seed}.exp.json'
    exp_path.write_text(json.dumps(exp))
    out = outdir / f'{name}.s{seed}.fps{fps}.json'
    log = outdir / f'{name}.s{seed}.fps{fps}.log'
    env = dict(os.environ)
    for k in ('XDG_DATA_HOME', 'XDG_CONFIG_HOME', 'XDG_CACHE_HOME'):
        p = PROJECT / 'tests/artifacts' / k.lower().replace('_home', '').replace('_', '-')
        p.mkdir(parents=True, exist_ok=True)
        env[k] = str(p)
    cmd = ['flock', str(LOCK), 'timeout', '600', 'nice', '-n', '10', os.environ.get('GODOT_BIN', 'godot'),
           '--headless', '--fixed-fps', str(fps), '--path', str(root), '--script', 'res://tools/sandbox.gd', '--',
           '--exp', str(exp_path.resolve()), '--world', 'large', '--seed', str(seed), '--out', str(out.resolve())]
    t0 = time.time()
    with log.open('w') as fh:
        rc = subprocess.run(cmd, stdout=fh, stderr=subprocess.STDOUT, cwd=root).returncode
    wall = time.time() - t0
    text = log.read_text(errors='replace')
    if rc != 0 or 'SCRIPT ERROR' in text or not out.exists():
        raise SystemExit(f'{name} fps{fps}: failed rc={rc}, see {log}')
    d = json.loads(out.read_text())
    ev = d.get('events', {})
    return {'wall_s': round(wall, 2), 'measured_s': d.get('measured_s'), 'kills': ev.get('kill', 0.0), 'leaks': ev.get('leak', 0.0),
            'damage': round(sum(float(t['damage']) for t in d['towers']), 1),
            'towers': {f"{i}:{t['recipe']}": t['damage'] for i, t in enumerate(d['towers'])},
            'events': {k: v for k, v in ev.items() if not k.startswith('tower.')}}

def rel(a, b):
    return None if not b else round(100.0 * (a - b) / b, 2)

def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default=str(PROJECT))
    ap.add_argument('--out', required=True)
    ap.add_argument('--only', nargs='*')
    ap.add_argument('--fps', nargs='*', type=int, default=list(FPS))
    ap.add_argument('--seeds', nargs='*', type=int, default=[3], help='Map seeds; means over seeds separate step bias from chaos')
    a = ap.parse_args()
    root = Path(a.root).resolve()
    out = Path(a.out).resolve()
    outdir = out.with_suffix('')
    outdir.mkdir(parents=True, exist_ok=True)
    res = {'root': str(root), 'fps': a.fps, 'experiments': {}}
    for name, cfg in EXPERIMENTS.items():
        if a.only and name not in a.only:
            continue
        per_seed = {sd: {fps: run_one(root, name, cfg, fps, outdir, sd) for fps in a.fps} for sd in a.seeds}
        def mean(fps, key):
            return sum(float(per_seed[sd][fps][key]) for sd in a.seeds) / len(a.seeds)
        base = a.fps[0]
        cmp = {}
        for fps in a.fps[1:]:
            cmp[str(fps)] = {'damage_pct': rel(mean(fps, 'damage'), mean(base, 'damage')), 'kills_pct': rel(mean(fps, 'kills'), mean(base, 'kills')),
                             'leaks_mean': [round(mean(base, 'leaks'), 2), round(mean(fps, 'leaks'), 2)],
                             'speedup': round(mean(base, 'wall_s') / max(mean(fps, 'wall_s'), 0.01), 2)}
        spread = {str(fps): {k: [per_seed[sd][fps][k] for sd in a.seeds] for k in ('kills', 'leaks', 'damage')} for fps in a.fps}
        res['experiments'][name] = {'runs': {str(sd): {str(f): v for f, v in r.items()} for sd, r in per_seed.items()}, 'vs_first': cmp, 'per_seed': spread}
        print(name, json.dumps(cmp), json.dumps(spread), flush=True)
    out.write_text(json.dumps(res, indent=2))
    return 0

if __name__ == '__main__':
    sys.exit(main())
