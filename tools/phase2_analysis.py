#!/usr/bin/env python3
"""Cross-candidate analysis of every measured Phase 2 campaign (read-only).

Reads work/balance_p2/repo/tests/artifacts/balance_p2/*/<profile>-<seed>.json and asks what actually
decides survival: enemy HP growth per wave, defence growth (spend, towers, grades, deep recipes),
income, and the profile policy. Writes a JSON digest for the report.

  python3 tools/phase2_analysis.py [--art DIR] [--out FILE]
"""
from __future__ import annotations
import argparse, glob, json, math, os, statistics as st
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEF_ART = ROOT / 'work/balance_p2/repo/tests/artifacts/balance_p2'


def load(art: Path):
    runs = []
    for p in glob.glob(str(art / '*' / '*-*.json')):
        if 'repeat' in p or 'engine' in p or os.sep + 'waves' + os.sep in p:
            continue
        try:
            d = json.load(open(p))
        except Exception:
            continue
        if not isinstance(d, dict) or d.get('profile') not in ('novice', 'average', 'expert') or not d.get('complete') or not d.get('waves'):
            continue
        d['_folder'] = Path(p).parent.name
        runs.append(d)
    return runs


def idx(w):
    return (w['map'] - 1) * 30 + w['wave']


def run_row(d):
    W = d['waves']
    last = W[-1]
    died = d['stop'] == 'castle_lost'
    # Enemy HP of cleared waves = real damage dealt (verified equal to the precalculated HP on leak-free waves).
    clear = [(idx(w), w['real_damage']) for w in W if w['leaks'] == 0 and w['real_damage'] > 0 and w['map'] == 1]
    growth = []
    for (a, ha), (b, hb) in zip(clear, clear[1:]):
        if b == a + 1 and ha > 0:
            growth.append(hb / ha)
    first_leak = next((idx(w) for w in W if w['leaks'] > 0), None)
    def at(n):
        w = next((w for w in W if idx(w) == n), None)
        if not w:
            return None
        s = w.get('setup') or []
        grades = [int(''.join(ch for ch in t['recipe'].split('{')[0] if ch.isdigit()) or 1) for t in s]
        return {'spent_mana': w['cumulative_spent']['mana'], 'spent_stones': w['cumulative_spent']['stones'],
                'towers': len(s), 'grade_sum': sum(grades), 'max_grade': max(grades) if grades else 0,
                'deep': sum(1 for t in s if int(t.get('graft_nodes', 0)) >= 2),
                'power_proxy': sum(2 ** (g - 1) * (1 + 0.5 * int(t.get('graft_nodes', 0))) for g, t in zip(grades, s)),
                'wallet_mana': w['wallet_end']['mana'], 'hp': w['castle_hp']}
    earned = sum(w['earned']['mana'] for w in W)
    return {'folder': d['_folder'], 'profile': d['profile'], 'seed': d['seed'], 'stop': d['stop'], 'died': died,
            'end': idx(last), 'end_hp': last['castle_hp'], 'first_leak': first_leak,
            'hp_growth_median': st.median(growth) if growth else None,
            'w5': at(5), 'w10': at(10), 'w15': at(15), 'w20': at(20), 'w25': at(25), 'w30': at(30),
            'end_state': at(idx(last)), 'earned_mana': earned, 'spent_mana': last['cumulative_spent']['mana'],
            'leaks_total': sum(w['leaks'] for w in W)}


def pearson(xs, ys):
    pts = [(x, y) for x, y in zip(xs, ys) if x is not None and y is not None]
    if len(pts) < 5:
        return None
    mx = st.mean(p[0] for p in pts); my = st.mean(p[1] for p in pts)
    sx = math.sqrt(sum((p[0] - mx) ** 2 for p in pts)); sy = math.sqrt(sum((p[1] - my) ** 2 for p in pts))
    if sx == 0 or sy == 0:
        return None
    return round(sum((p[0] - mx) * (p[1] - my) for p in pts) / (sx * sy), 3)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--art', type=Path, default=DEF_ART)
    ap.add_argument('--out', type=Path, default=ROOT / 'docs/research/balance_v1/phase2_analysis.json')
    a = ap.parse_args()
    rows = [run_row(d) for d in load(a.art)]
    by = defaultdict(list)
    for r in rows:
        by[(r['folder'], r['profile'])].append(r)
    digest = {'runs': len(rows), 'groups': {}, 'correlations': {}, 'profile_gap': {}}
    for (f, p), rs in sorted(by.items()):
        digest['groups'][f'{f}/{p}'] = {
            'n': len(rs), 'died': sum(r['died'] for r in rs),
            'ends': sorted(r['end'] for r in rs), 'first_leaks': sorted(r['first_leak'] for r in rs if r['first_leak']),
            'hp_growth_median': round(st.median([r['hp_growth_median'] for r in rs if r['hp_growth_median']]), 4) if any(r['hp_growth_median'] for r in rs) else None}
    # Correlations with the end wave among runs that really died (censored runs excluded).
    dead = [r for r in rows if r['died']]
    for prof in ('novice', 'average', 'expert', 'all'):
        rs = [r for r in dead if prof == 'all' or r['profile'] == prof]
        c = {}
        for k in ('spent_mana', 'towers', 'grade_sum', 'max_grade', 'deep', 'power_proxy', 'wallet_mana'):
            for wkey in ('w10', 'w20'):
                c[f'{wkey}.{k}'] = pearson([r[wkey][k] if r[wkey] else None for r in rs], [r['end'] for r in rs])
        c['hp_growth_median'] = pearson([r['hp_growth_median'] for r in rs], [r['end'] for r in rs])
        digest['correlations'][prof] = {'n': len(rs), **c}
    # Same candidate + seed: how far apart are the profiles (skill → waves)?
    gap = defaultdict(list)
    keyed = defaultdict(dict)
    for r in rows:
        keyed[(r['folder'], r['seed'])][r['profile']] = r
    for k, ps in keyed.items():
        if 'novice' in ps and 'average' in ps:
            gap['average_minus_novice'].append(ps['average']['end'] - ps['novice']['end'])
        if 'average' in ps and 'expert' in ps:
            gap['expert_minus_average'].append(ps['expert']['end'] - ps['average']['end'])
        if 'average' in ps and 'expert' in ps and ps['average']['w20'] and ps['expert']['w20']:
            gap['w20_spend_ratio_expert_over_average'].append(round(ps['expert']['w20']['spent_mana'] / max(1, ps['average']['w20']['spent_mana']), 3))
            gap['w20_power_ratio_expert_over_average'].append(round(ps['expert']['w20']['power_proxy'] / max(1e-9, ps['average']['w20']['power_proxy']), 3))
    digest['profile_gap'] = {k: {'n': len(v), 'median': st.median(v), 'min': min(v), 'max': max(v)} for k, v in gap.items() if v}
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_text(json.dumps({'digest': digest, 'rows': rows}, indent=1))
    print(json.dumps({k: v for k, v in digest.items() if k != 'groups'}, indent=1))


if __name__ == '__main__':
    main()
