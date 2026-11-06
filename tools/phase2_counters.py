#!/usr/bin/env python3
"""75 paired native counter fixtures at normal HP; no campaign-affordability claim."""
from __future__ import annotations
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
import re
from pathlib import Path
import statistics
import sys

ROOT = next(p for p in Path(__file__).resolve().parents if (p / 'project.godot').is_file())
sys.path.insert(0, str(ROOT / 'tools'))
sys.path.insert(0, str(ROOT / 'rules/python'))
from balance_combat import LOCK, project_output, run_probe, write_csv

MIXES = ('armored', 'boss_heavy', 'support')
LAYOUTS = ('baseline', 'stone', 'water', 'poison', 'light')
METRICS = ('leaked', 'castle_hp', 'damage_real', 'controlled_share', 'frozen_share',
           'support_healed', 'support_heal_suppressed', 'support_casts', 'spent_mana', 'spent_stones',
           'duration_s', 'kills', 'waves_cleared')


def build_cases(seeds, dt, start_wave=11, wave_cap=5, grade=3, delivery="replace"):
    from craft_target import quote, tower_stones
    from resolver import Node
    layouts = {}
    for name in LAYOUTS:
        recipes = [Node('electric', grade).to_json() for _ in range(4)] + [Node('ice', grade).to_json() for _ in range(2)]
        if name != 'baseline':
            if delivery == 'graft':
                picks={'stone':'armor_shred','water':'wet','poison':'heal_suppression','light':'dazzle'}
                recipes[0]=Node('electric',grade,{'chain':[Node(name,3,pick=picks[name])]}).to_json()
            else:
                recipes[0] = Node(name, grade).to_json()
        layouts[name] = dict(recipes=recipes, quote_mana=quote(recipes)[0], quote_stones=tower_stones(6))
    # This is an explicitly funded combat fixture. Actual spend differs and is recorded.
    wallet_mana = max(x['quote_mana'] for x in layouts.values())
    wallet_stones = max(x['quote_stones'] for x in layouts.values())
    cases = []
    for seed in seeds:
        for mix in MIXES:
            for name in LAYOUTS:
                cases.append(dict(id=f'{seed}-{mix}-{name}', seed=seed, mix=mix, layout=name,
                                  pair_id=f'{seed}-{mix}', map_index=1, start_wave=start_wave,
                                  dt=dt, wave_cap=wave_cap, wave_seconds=600, ladder=[1.0],
                                  mana_budget=wallet_mana, stone_budget=wallet_stones,
                                  towers=6, graft_nodes=1 if delivery=="graft" and name!="baseline" else 0, host_grade=grade,
                                  delivery=delivery,
                                  phase20=True, phase20_part='layers', **layouts[name]))
    return cases


def summarise(rows):
    summaries, paired = [], []
    for row in rows:
        if not row.get('affordable') or len(row.get('rungs', [])) != 1:
            raise ValueError(f"Missing measured normal-HP rung: {row['id']}")
        rung = row['rungs'][0]
        if rung['hp_mult'] != 1 or rung['host_grades'] != [row.get('host_grade',3)] * 6:
            raise ValueError(f"Changed HP/host grade: {row['id']}")
        summaries.append(dict(id=row['id'], seed=row['seed'], mix=row['mix'], layout=row['layout'],
                              pair_id=row['pair_id'], cells=[p['cell'] for p in row['purchases']],
                              complete_band=rung['complete_band'], mix_counts=rung['mix_counts'],
                              **{k: rung[k] for k in METRICS}))
    baselines = {r['pair_id']: r for r in summaries if r['layout'] == 'baseline'}
    for row in summaries:
        baseline = baselines[row['pair_id']]
        if row['cells'] != baseline['cells']:
            raise ValueError(f"Unpaired tower placement: {row['id']}")
        if row['mix_counts'] != baseline['mix_counts']:
            # A loss may stop the band early; retain actual exposure instead of rejecting it.
            exposure_equal = False
        else:
            exposure_equal = True
        paired.append(dict(id=row['id'], seed=row['seed'], mix=row['mix'], layout=row['layout'],
                           exposure_equal=exposure_equal, **{f'delta_{k}': row[k]-baseline[k] for k in METRICS}))
    means = []
    for mix in MIXES:
        for layout in LAYOUTS:
            group = [r for r in summaries if r['mix'] == mix and r['layout'] == layout]
            if group:
                means.append(dict(mix=mix, layout=layout, seeds=len(group),
                                  **{k: statistics.mean(r[k] for r in group) for k in METRICS}))
    return summaries, paired, means


def unexpected_errors(errors):
    # Same two exact shutdown diagnostic families as tests/run.sh; raw log retained.
    return [line for line in errors if not (
        line == 'ERROR: Pages in use exist at exit in PagedAllocator: N20RasterizerSceneDummy21GeometryInstanceDummyE'
        or re.match(r'^ERROR: [0-9]+ RID allocations .* were leaked at exit\.$', line))]


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--seeds', default='3,7,11,19,23')
    ap.add_argument('--jobs', type=int, default=1)
    ap.add_argument('--dt', type=float, default=.05)
    ap.add_argument('--override', type=Path)
    ap.add_argument('--out', required=True, type=Path)
    ap.add_argument('--start-wave', type=int, choices=(11,16), default=11)
    ap.add_argument('--wave-cap', type=int, default=5)
    ap.add_argument('--grade', type=int, choices=(3,4,5), default=3)
    ap.add_argument('--delivery', choices=('replace','graft'), default='replace')
    ap.add_argument('--timeout', type=int, default=3000)
    ap.add_argument('--resume', action='store_true', help='reuse complete identical native batches only')
    ap.add_argument('--manifest-only', action='store_true')
    a=ap.parse_args()
    if not 1 <= a.jobs <= 3: ap.error('--jobs must be 1..3')
    if not 0 < a.dt <= .05: ap.error('--dt must be >0 and <=0.05')
    if not 1 <= a.wave_cap <= 5: ap.error('--wave-cap must be 1..5')
    seeds=[int(x) for x in a.seeds.split(',')]
    if len(seeds) != len(set(seeds)) or not 1 <= len(seeds) <= 6:
        ap.error('provide 1..6 distinct seeds (15..90 cases)')
    if a.override:
        override=a.override.resolve()
        if not override.is_relative_to(ROOT.parent) or not override.is_file():
            ap.error('--override must be an existing task file')
        os.environ['RUNECRAFT_BALANCE_OVERRIDE']=str(override)
    out=project_output(a.out)
    cases=build_cases(seeds,a.dt,a.start_wave,a.wave_cap,a.grade,a.delivery)
    metadata=dict(schema=1, dt=a.dt, seeds=seeds, jobs=a.jobs, hp_mult=1, grade=a.grade, delivery=a.delivery,
                  band=f'm1 W{a.start_wave}-{a.start_wave+a.wave_cap-1}',
                  budget='funded combat fixture: common wallet = maximum quoted layout cost; no campaign affordability claim',
                  pairing='six common sharpshooter bodies, fixed selected host grade and cells; delivery=replace exchanges first electric, delivery=graft retains it and pays for G3 selected counter on chain',
                  support_schedule='every fifth non-boss expanded spawn index 2 becomes support; remaining non-boss slots brute; native cadence/radius',
                  limits=['No structures/passives or combat reinvestment.',
                          'Damage/healing totals depend on band survival; paired exposure_equal indicates matching spawned-kind counts.',
                          'Coarse dt is research only; repeat with --dt 0.016666666666666666 for acceptance.'])
    if a.override: metadata['override_sha256']=hashlib.sha256(a.override.read_bytes()).hexdigest()
    (out/'manifest.json').write_text(json.dumps(dict(metadata=metadata,cases=cases),indent=2))
    if a.manifest_only:
        print(json.dumps(dict(cases=len(cases),manifest=str(out/'manifest.json'))));return
    locks=[LOCK]+[LOCK.with_name(f'sim_slot{i}.lock') for i in range(2,a.jobs+1)]
    def one(i):
        rows=[]
        shard=cases[i::a.jobs]
        for offset in range(0,len(shard),3):
            batch=shard[offset:offset+3]
            folder=out/f'shard{i}'/f'batch{offset//3}'
            saved=folder/'counters.json'
            result=json.loads(saved.read_text()) if a.resume and saved.exists() else None
            reusable=(result is not None and result.get('metadata',{}).get('complete')
                and result['metadata'].get('override_sha256')==metadata.get('override_sha256')
                and result['metadata'].get('probe_sha256')==hashlib.sha256((ROOT/'tools/phase2_counter_probe.gd').read_bytes()).hexdigest()
                and result['metadata'].get('base_probe_sha256')==hashlib.sha256((ROOT/'tools/craft_target.gd').read_bytes()).hexdigest()
                and len(result.get('rows',[]))==len(batch)
                and all(all(row.get(k)==v for k,v in case.items()) for row,case in zip(result['rows'],batch)))
            if not reusable:
                result=run_probe('res://tools/phase2_counter_probe.gd',
                                 dict(metadata=metadata,cases=batch), folder,'counters',a.timeout,lock=locks[i])
            fatal=unexpected_errors(result['metadata'].get('runtime_errors',[]))
            if fatal: raise RuntimeError(str(fatal))
            rows.extend(result['rows'])
        return rows
    with ThreadPoolExecutor(max_workers=a.jobs) as pool:
        rows=[r for result in pool.map(one,range(a.jobs)) for r in result]
    order={c['id']:i for i,c in enumerate(cases)}
    rows.sort(key=lambda r:order[r['id']])
    if len(rows)!=len(cases):raise ValueError('Incomplete matrix')
    summary,paired,means=summarise(rows)
    result=dict(metadata=metadata,rows=rows,summary=summary,paired=paired,means=means)
    (out/'counters.json').write_text(json.dumps(result,indent=2))
    write_csv(summary,out/'summary.csv');write_csv(paired,out/'paired.csv');write_csv(means,out/'means.csv')
    print(json.dumps(dict(cases=len(rows),out=str(out/'counters.json'))))

if __name__=='__main__':main()
