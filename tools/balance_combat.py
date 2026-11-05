"""Bounded, serialized headless runtime measurement helpers (no gameplay writes)."""
import csv
import json
import os
from pathlib import Path
import shutil
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
LOCK = Path('/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock')


def project_output(path):
    path = Path(path).resolve()
    if not path.is_relative_to(ROOT):
        raise ValueError('Output must remain inside the project')
    path.mkdir(parents=True, exist_ok=True)
    return path


def write_csv(rows, path):
    flat = [{k: json.dumps(v, ensure_ascii=False) if isinstance(v, (dict, list)) else v
             for k, v in row.items()} for row in rows]
    with Path(path).open('w', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=list(dict.fromkeys(k for row in flat for k in row)))
        writer.writeheader()
        writer.writerows(flat)


def run_probe(script, manifest, outdir, stem, timeout=1200, lock=None):
    lock = lock or LOCK
    outdir = project_output(outdir)
    manifest_path = outdir / (stem + '-manifest.json')
    output = outdir / (stem + '.json')
    manifest_path.write_text(json.dumps(manifest, indent=2))
    # Remove stale successful results; a failed or timed-out run cannot reuse them.
    output.unlink(missing_ok=True)
    env = os.environ.copy()
    env.update(RUNE_BALANCE_MANIFEST=str(manifest_path), RUNE_BALANCE_OUT=str(output),
               XDG_DATA_HOME=str(outdir / 'home/data'),
               XDG_CONFIG_HOME=str(outdir / 'home/config'), XDG_CACHE_HOME=str(outdir / 'home/cache'))
    godot = env.get('GODOT_BIN') or shutil.which('godot') or shutil.which('godot4')
    if not godot:
        raise RuntimeError('Godot unavailable; no runtime measurements produced')
    name = f'{stem}-{os.getpid()}-{time.time_ns()}'
    # A second bounded allowance covers waiting for another authorized headless job.
    command = ['bash', 'tools/bg.sh', 'start', name, str(timeout * 2 + 45), '--',
               'flock', '-w', str(timeout), str(lock), 'timeout', '--kill-after=5', str(timeout),
               'nice', '-n', '10', godot, '--headless', '--path', str(ROOT),
               '--script', 'res://' + script.removeprefix('res://'), '--', '--world', 'classic', '--seed', '3']
    subprocess.run(command, cwd=ROOT, env=env, check=True, timeout=10)
    # bg.sh tracks the exact process. Short status waits keep the caller responsive.
    while True:
        result = subprocess.run(['bash', 'tools/bg.sh', 'wait', name, '15'], cwd=ROOT,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=20)
        if result.returncode == 124 and 'gave up waiting' in result.stdout:
            continue
        if result.returncode:
            log = ROOT / 'tests/artifacts/bg' / (name + '.log')
            raise RuntimeError(f'Runtime probe failed ({result.returncode}); see {log}')
        break
    value = json.loads(output.read_text())
    if not value.get('metadata', {}).get('complete'):
        raise RuntimeError(f'Incomplete probe: {output}')
    log = ROOT / 'tests/artifacts/bg' / (name + '.log')
    log_text = log.read_text()
    if any(marker in log_text for marker in ('SCRIPT ERROR:', 'Parse Error:', 'SANDBOX_ERROR')):
        raise RuntimeError(f'Godot reported a runtime/script error; see {log}')
    value['metadata']['runtime_log'] = str(log.relative_to(ROOT))
    value['metadata']['runtime_errors'] = [line for line in log_text.splitlines() if line.startswith('ERROR:')]
    value['metadata']['runtime_warnings'] = [line for line in log_text.splitlines() if line.startswith('WARNING:')]
    output.write_text(json.dumps(value, indent=2, ensure_ascii=False))
    return value
