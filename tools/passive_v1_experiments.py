#!/usr/bin/env python3
"""Finite paired sandbox experiments; real game, explicit timeout PID and retained inputs/results."""
import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
from copy import deepcopy
import hashlib
import json
import os
from pathlib import Path
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
CASES = [
    ('agony-burn', 'swift_decay', 'fire3{burn:[light1]}'),
    ('agony-poison', 'swift_decay', 'poison3{poison_tick:[light1]}'),
    ('agony-bleed', 'swift_decay', 'blood4{bleed:[light1]}'),
    ('bloom-area-fragments', 'expanse', 'meteor3'),
    ('bloom-field', 'expanse', 'volcano4'),
    ('bloom-trail', 'expanse', 'fire3'),
    ('fracture-cold', 'breaking_point', 'ice3{freeze:[light1]}'),
    ('fracture-charge', 'breaking_point', 'electric4{overload:[light1]}'),
    ('fracture-poison', 'breaking_point', 'poison3{toxic_stack:[light1]}'),
    ('fracture-bleed', 'breaking_point', 'blood4{intensity:[light1],rupture:[light1]}'),
    ('echo-direct', 'echo', 'light1{light_beam:[fire1]}'),
    ('echo-volcano', 'echo', 'volcano3{lava_blob:[fire1]}'),
    ('echo-golem', 'echo', 'golem3{golem_punch:[fire1]}'),
    ('echo-hive', 'echo', 'hive3{beetle_bite:[fire1]}'),
    ('echo-meteor', 'echo', 'meteor3{meteor_strike:[fire1]}'),
    ('echo-mini', 'echo', 'light1{light_beam:[golem1]}'),
    ('echo-burn', 'echo', 'fire3{burn:[light1]}'),
    ('echo-poison', 'echo', 'poison3{poison_tick:[light1]}'),
    ('echo-bleed', 'echo', 'blood3{bleed:[light1]}'),
    ('echo-golem-slam', 'echo', 'golem3{ground_slam:[fire1]}'),
]


def run_one(outdir, name, cfg):
    exp = outdir / (name + '.exp.json')
    out = outdir / (name + '.json')
    log = outdir / (name + '.log')
    engine = outdir / (name + '.engine.log')
    exp.write_text(json.dumps(cfg, indent=2) + '\n')
    env = dict(os.environ)
    for kind in ['DATA', 'CONFIG', 'CACHE']:
        target = ROOT / 'tests/artifacts' / ('xdg-' + kind.lower())
        target.mkdir(parents=True, exist_ok=True)
        env['XDG_' + kind + '_HOME'] = str(target)
    command = ['timeout', '--kill-after=5', '80', os.environ.get('GODOT_BIN', 'godot'),
               '--headless', '--fixed-fps', '60', '--path', str(ROOT), '--log-file', str(engine),
               '--script', 'res://tools/sandbox.gd', '--', '--exp', str(exp),
               '--world', 'classic', '--seed', str(cfg['seed']), '--out', str(out)]
    start = time.monotonic()
    with log.open('w') as handle:
        proc = subprocess.Popen(command, cwd=ROOT, env=env, stdout=handle, stderr=subprocess.STDOUT)
        pid = proc.pid
        rc = proc.wait()
    text = log.read_text()
    valid = False
    if rc == 0 and out.is_file():
        data = json.loads(out.read_text())
        valid = bool(data.get('towers')) and data.get('measured_s', 0) > 0
    script_error = any(x in text for x in ['SCRIPT ERROR:', 'Parse Error:', 'SANDBOX_ERROR'])
    result = dict(name=name, pid=pid, command=command, timeout_seconds=80,
                  wall_seconds=round(time.monotonic() - start, 3), returncode=rc,
                  script_error=script_error, valid_result=valid)
    print(name, 'OK' if valid and not script_error else 'FAILED', flush=True)
    return result


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--out-dir', type=Path, default=ROOT / 'tests/artifacts/passive-v1')
    ap.add_argument('--jobs', type=int, default=2)
    ap.add_argument('--cases', nargs='+', choices=[x[0] for x in CASES])
    ap.add_argument('--manifest', default='manifest.json')
    args = ap.parse_args()
    outdir = args.out_dir.resolve()
    outdir.mkdir(parents=True, exist_ok=True)
    jobs = []
    for name, passive, recipe in CASES:
        if args.cases and name not in args.cases:
            continue
        for mode in ['stream', 'waves']:
            cfg = dict(world='classic', seed=3, duration=40 if mode == 'stream' else 100,
                       warmup=0, speed=3,
                       enemies=(dict(interval=1.5, pack=3, pack_gap=0.15, hp=800, speed_mult=0.5)
                                if mode == 'stream' else dict(mode='waves', **{'from': 12, 'break': 0})),
                       towers=[dict(recipe=recipe, at=6, **{'class': 'sharpshooter'}, rarity='epic', passives=[])])
            for enabled in [False, True]:
                variant = deepcopy(cfg)
                variant['towers'][0]['passives'] = [[passive, 5]] if enabled else []
                jobs.append((outdir, f'{name}-{mode}-' + ('on' if enabled else 'off'), variant))
    manifest = []
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for future in as_completed([pool.submit(run_one, *job) for job in jobs]):
            manifest.append(future.result())
            (outdir / args.manifest).write_text(json.dumps(sorted(manifest, key=lambda x: x['name']), indent=2)+'\n')
    files = ['scripts/combat.gd', 'scripts/towers.gd', 'scripts/tower.gd', 'scripts/minis.gd',
             'data/towers_v1.json', 'data/rune_mechanics_v1.json', 'tools/sandbox.gd']
    (outdir / 'source-hashes.json').write_text(json.dumps({f: hashlib.sha256((ROOT/f).read_bytes()).hexdigest() for f in files}, indent=2)+'\n')
    assert len(manifest) == len(jobs) and all(x['valid_result'] and not x['script_error'] and x['returncode'] == 0 for x in manifest)

if __name__ == '__main__':
    main()
