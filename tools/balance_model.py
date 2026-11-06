#!/usr/bin/env python3
"""BA18 balance model: player capacity vs enemy demand, fitted on every measured campaign (no new runs).

  python3 tools/balance_model.py --art DIR --waves DIR [--new-waves DIR --new CAND] [--out FILE]

Inputs
  --art    profile_bot campaign folders (<profile>-<seed>.json + summary.json naming the override)
  --waves  exact wave tables (tools/phase2_waves.gd) of the measured candidates, c<cand>_s<seed>.json,
           generated on the data the campaigns ran on
  --new-waves / --new   tables of a proposed candidate: predictions without running it

Model
  demand    D(m, n)  total effective HP of local wave n on map m (armour-adjusted HP + shields)
  capacity  P(m, n) = K_pm * n^4  (fitted exponent 3.8-4.0 on novice map-1 deaths, R^2 0.984-0.986)
  index     f(m, n) = ln D - 4 ln n.  A run dies on map m at the first wave with f > ln K_pm.
  ln K per run is read from its death wave (midpoint of the death wave and the one before) or,
  when it cleared the map, bounded below by the hardest wave it cleared (W13-30).
Valid for n >= 13; earlier capacity rests on starting resources (see BALANCE_MODEL.md).
"""
from __future__ import annotations
import argparse, glob, json, math, re
from collections import defaultdict
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
A = 4.0


def tables(wdir: Path):
    out = {}
    for p in glob.glob(str(wdir / 'c*_s*.json')):
        m = re.match(r'c(.+)_s(\d+)\.json', Path(p).name)
        out[(m.group(1), int(m.group(2)))] = {(w['map'], w['wave']): w for w in json.load(open(p))['waves']}
    return out


def campaigns(art: Path, wanted: set):
    rows = []
    for summ in glob.glob(str(art / '*' / 'summary.json')):
        s = json.load(open(summ))
        cand = Path(str(s.get('override', ''))).stem
        if cand not in wanted:
            continue
        for p in glob.glob(str(Path(summ).parent / '*-*.json')):
            if not re.match(r'(novice|average|expert)-\d+$', Path(p).stem):
                continue
            d = json.load(open(p))
            if d.get('waves'):
                rows.append({'folder': Path(summ).parent.name, 'cand': cand, 'profile': d['profile'],
                             'seed': int(d['seed']), 'policy': d.get('policy_version', ''), 'stop': d.get('stop'),
                             'waves': d['waves']})
    return rows


def index(T, c, s, m, n):
    return math.log(T[(c, s)][(m, n)]['total']['ehp']) - A * math.log(n)


def capacities(T, r):
    """[(map, lnK, exact?)] for one run."""
    out = []
    for m in (1, 2, 3):
        W = [w for w in r['waves'] if w['map'] == m]
        if not W:
            break
        died = r['stop'] == 'castle_lost' and r['waves'][-1]['map'] == m
        if died:
            n = W[-1]['wave']
            out.append((m, (index(T, r['cand'], r['seed'], m, n) + index(T, r['cand'], r['seed'], m, max(1, n - 1))) / 2, True, n))
        elif r['waves'][-1]['map'] > m:
            out.append((m, max(index(T, r['cand'], r['seed'], m, n) for n in range(13, 31)), False, None))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--art', type=Path, default=ROOT / 'tests/artifacts/balance_p2')
    ap.add_argument('--waves', type=Path, required=True)
    ap.add_argument('--new-waves', type=Path)
    ap.add_argument('--new', default='24')
    ap.add_argument('--base', default='22')
    ap.add_argument('--out', type=Path, default=ROOT / 'docs/research/balance_v1/balance_model.json')
    a = ap.parse_args()
    T = tables(a.waves)
    runs = campaigns(a.art, {c for c, _ in T})
    rep = {'runs': len(runs), 'candidates': sorted({c for c, _ in T})}

    # 1. demand tables are exact: on leak-free waves the damage really dealt equals table HP + shields
    ratio = [w['real_damage'] / (T[(r['cand'], r['seed'])][(w['map'], w['wave'])]['total']['hp']
                                  + T[(r['cand'], r['seed'])][(w['map'], w['wave'])]['total']['shield'])
             for r in runs for w in r['waves'] if w['leaks'] == 0 and w['real_damage'] > 0
             and (w['map'], w['wave']) in T[(r['cand'], r['seed'])]]
    rep['table_check'] = {'waves': len(ratio), 'median': round(float(np.median(ratio)), 4),
                          'p10': round(float(np.percentile(ratio, 10)), 4), 'p90': round(float(np.percentile(ratio, 90)), 4)}

    # 2. capacity exponent: novice (policy v9/v10) map-1 deaths across three curve shapes (19, 22, 23)
    pts = [(math.log(n), k + A * math.log(n)) for r in runs if r['profile'] == 'novice' and r['policy'][8:11] in ('v9-', 'v10')
           for m, k, exact, n in capacities(T, r) if m == 1 and exact]
    x = np.array([p[0] for p in pts]); y = np.array([p[1] for p in pts])
    M = np.column_stack([np.ones(len(x)), x]); c, *_ = np.linalg.lstsq(M, y, rcond=None)
    r2 = 1 - ((y - M @ c) ** 2).sum() / ((y - y.mean()) ** 2).sum()
    rep['novice_capacity_fit'] = {'deaths': len(pts), 'lnK': round(float(c[0]), 3), 'exponent': round(float(c[1]), 3),
                                  'r2': round(float(r2), 4), 'resid_sd': round(float(np.std(y - M @ c)), 3)}

    # 3. per-run capacity on the base candidate (current bots: novice/average v9-v10, expert v10)
    caps = defaultdict(list)
    for r in runs:
        if r['cand'] != a.base or (r['profile'] == 'expert' and 'v10' not in r['policy']):
            continue
        for m, k, exact, n in capacities(T, r):
            caps[f"{r['profile']}/M{m}"].append({'seed': r['seed'], 'lnK': round(k, 3), 'exact': exact, 'death_wave': n})
    rep['capacity_base'] = caps
    rep['index_base'] = {f'M{m}': {n: round(float(np.median([index(T, a.base, s, m, n) for s in (3, 7, 11, 19, 23)])), 3)
                                   for n in range(1, 31)} for m in (1, 2, 3)}

    # 4. predictions for a proposed candidate (same bots, same capacities)
    if a.new_waves:
        T.update(tables(a.new_waves))
        pred = []
        for r in runs:
            if r['cand'] != a.base or (r['profile'] == 'expert' and 'v10' not in r['policy']) or \
               (r['profile'] == 'average' and 'v10' not in r['policy']):
                continue
            row = {'profile': r['profile'], 'seed': r['seed'],
                   'measured_base': f"M{r['waves'][-1]['map']} W{r['waves'][-1]['wave']}", 'maps': []}
            for m, k, exact, n in capacities(T, r):
                cross = next((w for w in range(13 if m == 1 else 5, 31) if index(T, a.new, r['seed'], m, w) > k), None)
                row['maps'].append({'map': m, 'lnK': round(k, 2), 'lower_bound': not exact,
                                    'predicted_death_wave': cross})
            pred.append(row)
        rep['prediction'] = {'candidate': a.new, 'rows': pred,
                             'index_new': {f'M{m}': {n: round(float(np.median([index(T, a.new, s, m, n) for s in (3, 7, 11, 19, 23)])), 3)
                                                     for n in range(1, 31)} for m in (1, 2, 3)}}
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_text(json.dumps(rep, indent=1))
    print(json.dumps({k: rep[k] for k in ('runs', 'table_check', 'novice_capacity_fit')}, indent=1))


if __name__ == '__main__':
    main()
