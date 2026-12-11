#!/usr/bin/env python3
"""Validate experiment controls before paired, common-complete-wave statistics."""
import argparse
import collections
import hashlib
import itertools
import json
from pathlib import Path
import statistics

from run_personas import WORK
ARMS=['root','shallow','deep']


def flatten(node,depth=0):
    out=[(node['rune'],int(node['grade']),depth)]
    for donors in node['grafts'].values():
        for donor in donors:
            out.extend(flatten(donor,depth+1))
    return out


def compact(t):
    return {k:t[k] for k in ['id','cell','class','rarity','rolls']}


def summary(values):
    return {'n':len(values),'mean':statistics.mean(values),'sd':statistics.stdev(values) if len(values)>1 else 0,'min':min(values),'max':max(values)} if values else {'n':0}


def damage_attribution_matches(row):
    shield = row.get('real_shield_damage', 0.0)
    attributed = sum(row['damage_by_tower'].values())
    residual = row['real_damage'] + shield - attributed
    return (
        abs(residual) < 0.001
        and abs(row.get('tower_damage_residual', 1) - residual) < 0.001
        and ('real_shield_damage' not in row or abs(shield - row['combat_stats'].get('real.shield', 0.0)) < 0.001)
    )


def main():
    p=argparse.ArgumentParser()
    p.add_argument('--tag',default='graft-accepted')
    p.add_argument('--out',type=Path)
    p.add_argument('--manifest',type=Path)
    a=p.parse_args()
    manifest_path = a.manifest or WORK/'runs'/f'{a.tag}-manifest.json'
    run_dir = manifest_path.parent
    destination = a.out or run_dir/f'{a.tag}-analysis.json'
    manifest = json.loads(manifest_path.read_text())
    errors=[]
    controls=[]
    runs={}
    cost_rows=[]
    wave_rows=[]
    for seed in manifest['seeds']:
        ds={}
        for arm in ARMS:
            path=run_dir/f'{a.tag}-{arm}-s{seed}.json'
            if not path.exists():
                errors.append(f's{seed} missing {arm}')
                continue
            ds[arm]=json.loads(path.read_text())
            runs[seed,arm]=ds[arm]
        if len(ds)!=3: continue
        r,s,d=(ds[x] for x in ARMS)
        checks={
            'checkpoint_identical':len({x['checkpoint_sha256'] for x in ds.values()})==1,
            'budget_identical':len({x['budget_cap'] for x in ds.values()})==1,
            'wallet_identical':len({x['checkpoint_wallet'] for x in ds.values()})==1,
            'before_setup_identical':r['before_setup']==s['before_setup']==d['before_setup'],
            'class_cell_rarity_identical':[[compact(t) for t in x['setup']] for x in ds.values()].count([compact(t) for t in r['setup']])==3,
            'runtime_hashes_identical':r['hashes']==s['hashes']==d['hashes'],
            'source_unchanged_during_run':all(x.get('hashes_at_start')==x['hashes'] for x in ds.values()),
            'map_path_identical':r.get('map_path_sha256')==s.get('map_path_sha256')==d.get('map_path_sha256'),
            'all_real_damage_attributed':all(damage_attribution_matches(row) for x in ds.values() for row in x['waves']),
            'allowed_pool_identical':r.get('allowed_rune_pool')==s.get('allowed_rune_pool')==d.get('allowed_rune_pool'),
            'receipt_spending_reconciles':all(abs(sum(p['mana'] for p in x['setup_purchases'])-x['setup_spent'])<1e-6 for x in ds.values()),
            'mini_spawn_deltas_reconcile':all(all(sum(row['mini_spawned'].get(kind,0) for row in x['waves'])==x['mini_spawned_total'].get(kind,0) for kind in ['volcano','hive','golem','meteor']) for x in ds.values()),
            'conversion_paid_deltas_reconcile':all(abs(sum(row['conversion_paid_mana'] for row in x['waves'])-x['rune_income'])<1e-6 for x in ds.values()),
            'same_stone_investment':len({x['stones_spent'] for x in ds.values()})==1,
            'all_within_budget':all(x['setup_spent']<=x['budget_cap']+1e-6 for x in ds.values()),
            'no_passives':all(p is None for x in ds.values() for t in x['setup'] for p in t['passives']),
            'same_graft_roots':[(t['rune']['rune'],t['rune']['grade']) for t in s['setup']]==[(t['rune']['rune'],t['rune']['grade']) for t in d['setup']],
            'same_donors_per_tower':all(bool(collections.Counter((rid,g) for rid,g,dep in flatten(st['rune']) if dep)) and collections.Counter((rid,g) for rid,g,dep in flatten(st['rune']) if dep)==collections.Counter((rid,g) for rid,g,dep in flatten(dt['rune']) if dep) for st,dt in zip(s['setup'][:3],d['setup'][:3])),
            'shallow_depth1':all(t['depth']==1 for t in s['setup'][:3]),
            'deep_depth3':all(t['depth']==3 for t in d['setup'][:3]),
            'root_depth0':all(t['depth']==0 for t in r['setup']),
            'graft_exact_equal_spend':s['setup_spent']==d['setup_spent'],
            'grade_arm_preserves_root_identity':all(t['rune']['rune']==base['rune']['rune'] and t['rune']['grade']>=base['rune']['grade'] for t,base in zip(r['setup'],r['before_setup'])),
            'purchases_at_W10':all(int(p['wave'])==10 for x in ds.values() for p in x['setup_purchases']),
            'frozen_setups':all(row['setup']==x['setup'] for x in ds.values() for row in x['waves']),
            'checkpoint_hash_valid':all(hashlib.sha256(Path(x['checkpoint']).read_bytes()).hexdigest()==x['checkpoint_sha256'] for x in ds.values()),
        }
        controls.append({'seed':seed,'checks':checks})
        errors.extend(f's{seed}: {k}' for k,v in checks.items() if not v)
        for arm,x in ds.items():
            by_depth=collections.defaultdict(float)
            by_kind=collections.defaultdict(float)
            for rec in x['setup_purchases']:
                by_depth[str(rec.get('graft_depth',0))]+=rec['mana']
                by_kind[rec['kind']]+=rec['mana']
            cost_rows.append({'seed':seed,'arm':arm,'cap':x['budget_cap'],'spent':x['setup_spent'],'unspent':x['budget_unspent'],'cost_by_purchase_depth':dict(by_depth),'cost_by_kind':dict(by_kind),'nodes_by_depth':dict(collections.Counter(dep for t in x['setup'] for _,_,dep in flatten(t['rune']))),'roots':[(t['rune']['rune'],t['rune']['grade']) for t in x['setup']],'donor_multiset':dict(collections.Counter(f'{rid}{g}' for t in x['setup'] for rid,g,dep in flatten(t['rune']) if dep))})
            for row in x['waves']:
                wave_rows.append({'seed':seed,'arm':arm,**{k:row[k] for k in ['wave','lost','hp','hp_lost','kills','leaks','real_damage','duration','real_dps','dps_per_mana_spent','dps_per_mana_budget']},'mini_spawned':row.get('mini_spawned',{}),'conversion_paid_mana':row.get('conversion_paid_mana',0),'conversion_paid_by_source':row.get('conversion_paid_by_source',{}),'combat_stats':row['combat_stats'],'damage_by_tower':row.get('damage_by_tower',{}),'tower_damage_residual':row.get('tower_damage_residual')})
    if len(manifest['results']) != 4*len(manifest['seeds']): errors.append('manifest does not have one baseline and three arms per seed')
    if not all(rec.get('valid_result') for rec in manifest['results']): errors.append('manifest has invalid process result')
    global_hashes={json.dumps(x['hashes'],sort_keys=True) for x in runs.values()}
    if len(global_hashes)!=1: errors.append('runtime source hashes differ across seeds')
    pairs=[]
    for left,right in itertools.combinations(ARMS,2):
        per_seed=[]
        for seed in manifest['seeds']:
            if (seed,left) not in runs or (seed,right) not in runs: continue
            x,y=runs[seed,left],runs[seed,right]
            complete_x={int(r['wave']):r for r in x['waves'] if not r['lost']}
            complete_y={int(r['wave']):r for r in y['waves'] if not r['lost']}
            common=sorted(set(complete_x)&set(complete_y))
            if not common: continue
            def metrics(rows,run):
                damage=sum(r['real_damage'] for r in rows)
                duration=sum(r['duration'] for r in rows)
                return {'real_dps':damage/duration,'dps_per_mana_spent':damage/duration/run['spent'],'dps_per_mana_budget':damage/duration/(run['spent']-run['setup_spent']+run['budget_cap']),'kills':sum(r['kills'] for r in rows),'leaks':sum(r['leaks'] for r in rows),'hp_lost':sum(r['hp_lost'] for r in rows)}
            xm,ym=metrics([complete_x[w] for w in common],x),metrics([complete_y[w] for w in common],y)
            per_seed.append({'seed':seed,'common_waves':common,'left':xm,'right':ym,'delta_right_minus_left':{k:ym[k]-xm[k] for k in xm},'completed_delta':y['completed']-x['completed'],'hp_end_delta':y['hp']-x['hp']})
        delta={k:summary([s['delta_right_minus_left'][k] for s in per_seed]) for k in ['real_dps','dps_per_mana_spent','dps_per_mana_budget','kills','leaks','hp_lost']}
        pairs.append({'left':left,'right':right,'paired_seeds':per_seed,'paired_deltas':delta,'completed_delta':summary([s['completed_delta'] for s in per_seed]),'left_seed_DPS_spread':summary([s['left']['real_dps'] for s in per_seed]),'right_seed_DPS_spread':summary([s['right']['real_dps'] for s in per_seed])})
    all_common=set.intersection(*({int(r['wave']) for r in x['waves'] if not r['lost']} for x in runs.values())) if runs else set()
    fixed_horizon={}
    for arm in ARMS:
        values=[]
        for seed in manifest['seeds']:
            if (seed,arm) not in runs: continue
            x=runs[seed,arm]
            rows=[r for r in x['waves'] if int(r['wave']) in all_common]
            if rows: values.append({'seed':seed,**metrics(rows,x)})
        fixed_horizon[arm]={'per_seed':values,'metrics':{key:summary([v[key] for v in values]) for key in ['real_dps','dps_per_mana_spent','dps_per_mana_budget','kills','leaks','hp_lost']}}
    stats=collections.defaultdict(lambda:collections.defaultdict(float))
    for row in wave_rows:
        for key,value in row['combat_stats'].items(): stats[row['arm']][key]+=value
    fixed_counters=collections.defaultdict(lambda:collections.defaultdict(float))
    fixed_duration=collections.defaultdict(float)
    for row in wave_rows:
        if row['wave'] in all_common:
            fixed_duration[row['arm']]+=row['duration']
            for key,value in row['combat_stats'].items(): fixed_counters[row['arm']][key]+=value
    counter_keys=set().union(*(set(counter) for counter in stats.values()))|{'graft_trigger','graft_burst','freeze','freeze_nova','kill_frozen','shard','shard_miss','conv.hp','conv.late','mini_payload.attack'}
    for arm in ARMS:
        for key in counter_keys:
            stats[arm].setdefault(key,0)
            fixed_counters[arm].setdefault(key,0)
    fixed_counter_rates={arm:{key:value/fixed_duration[arm] if fixed_duration[arm] else 0 for key,value in counter.items()} for arm,counter in fixed_counters.items()}
    diagnostics=[]
    for rec in manifest['results']:
        path=Path(rec['command'][rec['command'].index('--out')+1]).with_suffix('.log')
        log=path.read_text() if path.exists() else ''
        diagnostics.append({'log':str(path),'returncode':rec['returncode'],'script_error':rec['script_error'],'engine_error_lines':sum(line.startswith('ERROR:') for line in log.splitlines()),'engine_warning_lines':sum(line.startswith('WARNING:') for line in log.splitlines()),'cleanup_leak_diagnostics':('were leaked at exit' in log or 'was leaked at exit' in log)})
    for arm in ARMS:
        for key in ['graft_trigger','graft_burst','freeze','freeze_nova','kill_frozen','shard','shard_miss','conv.hp','conv.late']:
            stats[arm].setdefault(key,0)
    result={'fixed_horizon_combat_counter_totals':{arm:dict(counter) for arm,counter in fixed_counters.items()},'fixed_horizon_combat_counter_per_s':fixed_counter_rates,'combat_counter_totals_horizon':'Each arm full observed lifetime, unequal wave horizons; use fixed_horizon counters for common complete waves.','global_runtime_hash_count':len(global_hashes),'all_arms_common_complete_waves':sorted(all_common),'fixed_horizon':fixed_horizon,'income_by_arm':{arm:summary([x.get('rune_income',0) for (seed,a),x in runs.items() if a==arm]) for arm in ARMS},'diagnostics':diagnostics,'tag':a.tag,'valid_controls':not errors,'errors':errors,'seed_count':len(manifest['seeds']),'controls':controls,'costs':cost_rows,'pairs':pairs,'combat_counter_totals':{a:dict(v) for a,v in stats.items()},'survival':{arm:summary([x['completed'] for (s,a),x in runs.items() if a==arm]) for arm in ARMS},'limitations':['Fixed W10 intervention and frozen later purchases measure these authored trees on volley/sharpshooter, not all graft policies/classes.','Budget allowance is equal within seed; actual spend differs because unchanged craft fees and indivisible grade upgrades.','Deep and shallow have identical roots/donors but nesting changes carriers, depth falloff and activation together.','Loss-wave rows are excluded from paired DPS/kills/leaks comparisons; survival includes losses.','Headless real simulation validates mechanics, not GPU presentation.','Zero absent counters mean no events observed, not missing mechanic support. These Ice G3 donors never author Ice G4 shards; mini summon coverage is Volcano only.']}
    destination.write_text(json.dumps(result,indent=2))
    (destination.with_suffix('.waves.json')).write_text(json.dumps(wave_rows,indent=2))
    print(json.dumps({'valid_controls':result['valid_controls'],'errors':errors,'seed_count':result['seed_count'],'survival':result['survival'],'pairs':[{k:v for k,v in pair.items() if k in ['left','right','paired_deltas','completed_delta']} for pair in pairs]},indent=2))
    return bool(errors)

if __name__=='__main__':
    raise SystemExit(main())
