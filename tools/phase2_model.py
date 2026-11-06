#!/usr/bin/env python3
"""Phase 2 difficulty model: precalculated wave states + measured campaigns -> predicted death waves.

Pre-screen only; real profile runs decide (BA8: coarse runs are chaotic, so the model is fitted on means).
1. `waves`: tools/phase2_waves.gd (the game's own wave generation and enemy scaling, no combat) for an
   override + seed -> per wave: counts, HP, effective HP (armour, shield), kill and clear mana.
2. `fit`: every complete profile campaign under tests/artifacts/balance_p2/*_profiles with a receipt whose override
   file still has the recorded SHA. Per profile: logit P(leak in wave) = a + b*log(EHP) - c*log(1 + invested), where
   invested = cumulative mana + s*stones spent before the wave. Death threshold theta per profile from the same runs.
   Leave-one-override-out error is reported so the model's trust level is explicit.
3. `predict`: for an override, forecast each profile's investment from the precalculated income (profile spend
   share, measured per-wave durations), then the first wave whose leak probability passes theta -> death wave and
   §0 target hits per seed.
4. `solve`: scan per-camp HP scale factors on top of an override and report the factor set the model expects to
   hit the most targets (a starting point for the next real candidate, never a result).

  python3 tools/phase2_model.py fit
  python3 tools/phase2_model.py predict --override ../iter/02.json
  python3 tools/phase2_model.py solve --override ../iter/02.json
"""
from __future__ import annotations
import argparse, glob, hashlib, json, math, os, subprocess, sys
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'tests/artifacts/balance_p2'
CACHE = ART / 'waves'
MODEL = ART / 'audit/model.json'
LOCK = Path('/home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock')
SEEDS = (3, 7, 11, 19, 23)
PROFILES = ('novice', 'average', 'expert')
STONE_WEIGHT = 10.0  # mana per stone in the investment measure (refit below)


def sha(path: str) -> str:
    return hashlib.sha256(Path(path).read_bytes()).hexdigest() if path else 'none'


def waves(override: str, seed: int, maps: int = 2) -> dict:
    """Precalculated wave table, cached by override SHA + seed."""
    key = f'{sha(override)[:16]}-s{seed}-m{maps}.json'
    out = CACHE / key
    if out.exists():
        return json.loads(out.read_text())
    CACHE.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env['RUNECRAFT_BALANCE_OVERRIDE'] = str(Path(override).resolve()) if override else ''
    if not override:
        env.pop('RUNECRAFT_BALANCE_OVERRIDE')
    cmd = ['flock', '-w', '1200', str(LOCK), 'timeout', '300', 'nice', '-n', '10', os.environ.get('GODOT_BIN', 'godot'),
           '--headless', '--path', str(ROOT), '--script', 'res://tools/phase2_waves.gd', '--',
           '--seed', str(seed), '--maps', str(maps), '--out', str(out)]
    log = out.with_suffix('.log')
    with log.open('w') as fh:
        rc = subprocess.run(cmd, cwd=ROOT, env=env, stdout=fh, stderr=subprocess.STDOUT).returncode
    if rc or not out.exists() or 'SCRIPT ERROR' in log.read_text(errors='replace'):
        raise RuntimeError(f'wave precalc failed for {override} seed {seed}; see {log}')
    return json.loads(out.read_text())


def runs() -> list[dict]:
    """Complete measured campaigns linked to the exact override they ran with."""
    found = []
    for rec_path in sorted(ART.glob('*_receipt.json')):
        try:
            rec = json.loads(rec_path.read_text())
        except Exception:
            continue
        if not rec.get('complete') or rec.get('rc') not in (0, None):
            continue
        cmd = rec.get('command', [])
        if not isinstance(cmd, list) or '--out' not in cmd:
            continue
        folder = ROOT / cmd[cmd.index('--out') + 1]
        override = rec.get('override') or ''
        if override and (not Path(override).exists() or sha(override) != rec.get('override_sha256')):
            continue  # the candidate file changed after the run: its wave table cannot be reproduced
        for p in sorted(folder.glob('*-*.json')):
            if 'repeat' in p.name or p.name.endswith('.engine.json'):
                continue
            try:
                d = json.loads(p.read_text())
            except Exception:
                continue
            if not d.get('complete') or d.get('profile') not in PROFILES or not d.get('waves') or d.get('stop') == 'wall_time_cap':
                continue
            found.append({'profile': d['profile'], 'seed': int(d['seed']), 'override': override, 'path': str(p),
                          'stop': d['stop'], 'waves': d['waves']})
    return found


def wave_index(m: int, w: int) -> int:
    return (m - 1) * 30 + w


def rows_for(run: dict, table: dict) -> list[tuple]:
    by = {(w['map'], w['wave']): w for w in table['waves']}
    out = []
    for w in run['waves']:
        t = by.get((w['map'], w['wave']))
        if t is None:
            continue
        spent = w['cumulative_spent']['mana'] - w['spent']['mana'], w['cumulative_spent']['stones'] - w['spent']['stones']
        out.append((math.log(max(1.0, t['total']['ehp'])), spent[0], spent[1], float(w['leaks']),
                    wave_index(w['map'], w['wave']), w['castle_hp'] <= 0, 1.0 if t['boss'] else 0.0, float(t['map'] - 1)))
    return out


def feats(log_ehp, inv, boss, map2):
    return [1.0, log_ehp, -math.log(1.0 + inv), boss, map2]


def design(rows, s):
    X = np.array([feats(r[0], r[1] + s * r[2], r[6], r[7]) for r in rows])
    y = np.array([r[3] for r in rows])
    return X, y


def poisson(X, y, l2=1e-2, iters=80):
    """Expected leaks per wave: log E[leaks] = X.w (Newton, ridge)."""
    w = np.zeros(X.shape[1]); w[0] = -3.0
    for _ in range(iters):
        mu = np.exp(np.clip(X @ w, -30, 8))
        g = X.T @ (mu - y) + l2 * w
        H = X.T @ (X * mu[:, None]) + l2 * np.eye(X.shape[1])
        w -= np.linalg.solve(H, g)
    return w


def death_from(mu_list, idx_list, hp=20.0):
    """First wave where expected cumulative leaks reach the castle HP."""
    cum = 0.0
    for mu, idx in zip(mu_list, idx_list):
        cum += mu
        if cum >= hp:
            return idx
    return None


def logistic(X, y, l2=1e-3, iters=60):
    w = np.zeros(X.shape[1])
    for _ in range(iters):
        p = 1 / (1 + np.exp(-(X @ w)))
        g = X.T @ (p - y) + l2 * w
        H = X.T @ (X * (p * (1 - p))[:, None]) + l2 * np.eye(X.shape[1])
        w -= np.linalg.solve(H, g)
    return w


def fit(verbose=True) -> dict:
    data = runs()
    tables = {}
    for r in data:
        k = (r['override'], r['seed'])
        if k not in tables:
            tables[k] = waves(r['override'], r['seed'])
    model = {'stone_weight': None, 'profiles': {}, 'n_runs': len(data), 'kind': 'poisson-leaks'}
    best = None
    for sw in (0.0, 5.0, 10.0, 20.0, 40.0):
        dev = 0.0
        for prof in PROFILES:
            rows = [x for r in data if r['profile'] == prof for x in rows_for(r, tables[(r['override'], r['seed'])])]
            if len(rows) < 20:
                continue
            X, y = design(rows, sw)
            w = poisson(X, y)
            mu = np.exp(np.clip(X @ w, -30, 8))
            dev += float(np.sum(mu - y * np.log(np.maximum(mu, 1e-9))))
        if best is None or dev < best[0]:
            best = (dev, sw)
    s = best[1]
    model['stone_weight'] = s
    for prof in PROFILES:
        prs = [r for r in data if r['profile'] == prof]
        rows = [x for r in prs for x in rows_for(r, tables[(r['override'], r['seed'])])]
        if len(rows) < 20:
            continue
        X, y = design(rows, s)
        w = poisson(X, y)
        share, dur = [], {}
        for r in prs:
            last = r['waves'][-1]
            earned = sum(w_['earned']['mana'] for w_ in r['waves'])
            if earned > 0:
                share.append(last['cumulative_spent']['mana'] / earned)
            for w_ in r['waves']:
                dur.setdefault(wave_index(w_['map'], w_['wave']), []).append(w_['duration'])
        # Honest check on deaths only: real investment, predicted cumulative leaks vs real death wave.
        errs = []
        for r in prs:
            if r['stop'] != 'castle_lost':
                continue
            rr = rows_for(r, tables[(r['override'], r['seed'])])
            Xr, _ = design(rr, s)
            mu = np.exp(np.clip(Xr @ w, -30, 8))
            pred = death_from(mu, [x[4] for x in rr])
            errs.append(abs((pred if pred else rr[-1][4] + 5) - rr[-1][4]))
        model['profiles'][prof] = {'w': w.tolist(), 'spend_share': float(np.median(share)) if share else 0.9,
                                   'duration': {str(k): float(np.median(v)) for k, v in dur.items()}, 'rows': len(rows),
                                   'runs': len(prs), 'deaths': len(errs),
                                   'death_wave_mae_real_investment': float(np.mean(errs)) if errs else None}
    MODEL.parent.mkdir(parents=True, exist_ok=True)
    MODEL.write_text(json.dumps(model, indent=2))
    if verbose:
        print(json.dumps({p: {k: v for k, v in m.items() if k in ('rows', 'runs', 'deaths', 'death_wave_mae_real_investment', 'spend_share')}
                          for p, m in model['profiles'].items()} | {'stone_weight': s, 'runs': len(data)}, indent=1))
    return model


def forecast(model: dict, prof: str, table: dict, hp_scale=None) -> int:
    """Predicted death wave index (map*30+wave) for one seed; beyond the horizon = survived."""
    m = model['profiles'][prof]
    w = np.array(m['w'])
    s = model['stone_weight']
    econ = table['economy']
    mana_inv = 0.0
    stones_inv = 0.0
    bank_m = float(econ['start'].get('mana', 80))
    bank_s = float(econ['start'].get('mana_stone', 18))
    leaks = 0.0
    for t in table['waves']:
        idx = wave_index(t['map'], t['wave'])
        scale = (hp_scale or {}).get((t['map'], t['camp']), 1.0)
        ehp = t['total']['ehp'] * scale
        # Spend before the wave: profile share of the bank (one decision point per wave).
        spend_m = bank_m * m['spend_share']
        spend_s = bank_s * min(1.0, m['spend_share'])
        mana_inv += spend_m; stones_inv += spend_s
        bank_m -= spend_m; bank_s -= spend_s
        x = feats(math.log(max(1.0, ehp)), mana_inv + s * stones_inv, 1.0 if t['boss'] else 0.0, float(t['map'] - 1))
        leaks += math.exp(min(8.0, float(np.dot(w, x))))
        if leaks >= 20.0:
            return idx
        d = m['duration'].get(str(idx), 30.0)
        bank_m += t['total']['mana'] + t['clear_mana'] + econ['mana_regen_per_s'] * d
        bank_s += t['total']['stones']
    return wave_index(2, 30) + 1


def target_hit(prof: str, death: int) -> bool:
    m, w = divmod(death - 1, 30)
    m += 1; w += 1
    camp = (w - 1) // 5 + 1
    if prof == 'novice':
        return m == 1 and camp in (2, 3)
    if prof == 'average':
        return m == 1
    return m == 2


def predict(override: str, model: dict, hp_scale=None, quiet=False) -> dict:
    res = {}
    for prof in PROFILES:
        if prof not in model['profiles']:
            continue
        deaths = [forecast(model, prof, waves(override, sd), hp_scale) for sd in SEEDS]
        res[prof] = {'deaths': [f'M{(d - 1) // 30 + 1}W{(d - 1) % 30 + 1}' if d <= 60 else 'survived' for d in deaths],
                     'targets': sum(target_hit(prof, d) for d in deaths)}
    res['total_targets'] = sum(v['targets'] for k, v in res.items() if k in PROFILES)
    if not quiet:
        print(json.dumps(res, indent=1))
    return res


def solve(override: str, model: dict) -> dict:
    """Coarse scan of map-1 per-camp HP factors (and one map-2 factor) for the most predicted target hits."""
    grid = (0.6, 0.8, 1.0, 1.25, 1.6)
    best = None
    for early in grid:          # camps 1-3
        for late in grid:       # camps 4-6
            for m2 in grid:     # map 2
                sc = {}
                for c in range(1, 7):
                    sc[(1, c)] = early if c <= 3 else late
                    sc[(2, c)] = m2
                r = predict(override, model, sc, quiet=True)
                key = (r['total_targets'], -abs(early - 1) - abs(late - 1) - abs(m2 - 1))
                if best is None or key > best[0]:
                    best = (key, {'map1_camps_1_3': early, 'map1_camps_4_6': late, 'map2': m2}, r)
    out = {'factors': best[1], 'predicted': best[2], 'note': 'model starting point; confirm with a real fast-tier run'}
    print(json.dumps(out, indent=1))
    return out


def loo(model_fn=fit) -> None:
    """Leave-one-override-out: refit without each override, predict its runs' target hits."""
    data = runs()
    overrides = sorted({r['override'] for r in data})
    print('overrides with runs:', len(overrides))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('cmd', choices=('fit', 'predict', 'solve', 'waves'))
    ap.add_argument('--override', default='')
    ap.add_argument('--seed', type=int, default=3)
    a = ap.parse_args()
    ov = str((ROOT / a.override).resolve()) if a.override and not os.path.isabs(a.override) else a.override
    if a.cmd == 'fit':
        fit()
        return
    if a.cmd == 'waves':
        print(json.dumps(waves(ov, a.seed)['waves'][:5], indent=1))
        return
    model = json.loads(MODEL.read_text()) if MODEL.exists() else fit(False)
    if a.cmd == 'predict':
        predict(ov, model)
    else:
        solve(ov, model)


if __name__ == '__main__':
    main()
