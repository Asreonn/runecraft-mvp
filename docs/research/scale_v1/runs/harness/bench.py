#!/usr/bin/env python3
"""Spec-only experiments against a byte-preserved game copy; bounded subprocesses."""
import concurrent.futures as cf
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[2]
RUNS = ROOT / 'runs'
PROJECT = RUNS / 'copies/pristine'
SPEC = json.loads((PROJECT / 'data/rune_mechanics_v1.json').read_text())
RECIPES = {
    'fire3': 'fire3', 'ice3': 'ice3', 'electric3': 'electric3',
    'poison3': 'poison3', 'stone3': 'stone3',
    'hit_graft': 'fire3{fire_hit:[electric3,electric3,electric3]}',
    'dot_graft': 'fire3{burn:[electric3,electric3,electric3]}',
    'freeze_graft': 'ice5{freeze:[electric3,electric3,electric3]}',
    'hive3': 'hive3', 'volcano3': 'volcano3', 'meteor3': 'meteor3',
    'user_combo': 'ice5{ice_shards:[electric3{chain:[ice3]}]}',
    'electric5': 'electric5', 'poison5': 'poison5', 'blood3': 'blood3', 'blood5': 'blood5',
}
KEYS = {'ice': 'cold_threshold', 'electric': 'charge_max', 'poison': 'max_stacks', 'blood': 'max_int'}

def overrides(attack=1, hit=1, count=1, hp=1, thresholds=1, coef=1):
    d = dict(zip(['scale.attack_speed','scale.hit_damage','scale.enemy_count','scale.enemy_hp'], [attack,hit,count,hp]))
    for rune, key in KEYS.items():
        mult = thresholds.get(rune,1) if isinstance(thresholds,dict) else thresholds
        for grade, stats in SPEC['runes'][rune]['grades'].items():
            if key in stats:
                # Explicit half-up integer policy; runtime itself casts thresholds to int.
                d[f'runes.{rune}.grades.{grade}.{key}'] = int(stats[key]*mult+0.5)
    d['carriers.projectile_hit.coef'] = coef
    return d

def profiles():
    d = {'baseline': overrides()}
    for name, count, hp in [('A',1.5,0.67),('B',2,0.5)]:
        for t in [1,1.5,2]:
            d[f'{name}_t{t}'] = overrides(2,.5,count,hp,t)
    return d

def one(job):
    profile, over, rid, n, stage, mode = job
    folder = RUNS / mode / profile
    folder.mkdir(parents=True,exist_ok=True)
    stem = f's{stage:02d}_{rid}_n{n}'
    inp, out = folder/(stem+'.input.json'), folder/(stem+'.json')
    exp = {'world':'classic','seed':3,'duration':2400 if mode=='waves' else 90,'warmup':0,'speed':3,
           'enemies':{'mode':'waves','from':stage,'break':3},
           'towers':[{'recipe':RECIPES[rid],'at':p} for p in ([8] if n==1 else [6,10,14])], 'spec':over}
    if mode=='stream':
        exp.update(duration=75,warmup=15)
        exp['enemies']={'mode':'stream','hp':14*1.22**(stage-1),'interval':3.4,'pack':round(4*over['scale.enemy_count']),'pack_gap':.2,'kinds':['normal','normal','fast','brute']}
    inp.write_text(json.dumps(exp,indent=2))
    script = str(RUNS/'harness/wave_observer.gd') if mode=='waves' else 'res://tools/sandbox.gd'
    cmd = ['godot','--headless','--fixed-fps','60','--path',str(PROJECT),'--script',script,'--','--exp',str(inp),'--world','classic','--seed','3','--out',str(out)]
    if out.exists():
        return stem, 'cached'
    start=time.monotonic()
    with (folder/(stem+'.log')).open('w') as log:
        try:
            p=subprocess.run(cmd,stdout=log,stderr=subprocess.STDOUT,timeout=150,env={**os.environ,'GODOT_SILENCE_ROOT_WARNING':'1','XDG_CONFIG_HOME':str(RUNS/'environment/config'),'XDG_DATA_HOME':str(RUNS/'environment/data'),'XDG_CACHE_HOME':str(RUNS/'environment/cache')})
            status=p.returncode
        except subprocess.TimeoutExpired:
            status='timeout'
    meta={'command':cmd,'returncode':status,'wall_s':time.monotonic()-start}
    (folder/(stem+'.meta.json')).write_text(json.dumps(meta,indent=2))
    if status!=0 or not out.exists():
        return stem, 'FAILED '+str(status)
    data=json.loads(out.read_text())
    if mode=='waves' and not data.get('complete_wave'):
        return stem,'INCOMPLETE'
    if len(data['towers'])!=n:
        return stem,'TOWER_MISMATCH'
    return stem,'ok'

def run(profs, recipes=None, stages=(3,8,13,20), counts=(1,3),mode='waves',workers=6):
    jobs=[(p,o,r,n,s,mode) for p,o in profs.items() for r in (recipes or RECIPES) for n in counts for s in stages]
    (RUNS/'harness/profiles.json').write_text(json.dumps(profs,indent=2))
    print(f'RUN {len(jobs)} cases workers={workers}',flush=True)
    fail=[]
    with cf.ThreadPoolExecutor(max_workers=workers) as ex:
        for i,(stem,status) in enumerate(ex.map(one,jobs),1):
            if status not in ('ok','cached'):fail.append((stem,status))
            if i%16==0 or status not in ('ok','cached'):print(i,len(jobs),stem,status,flush=True)
    print('DONE failures='+json.dumps(fail),flush=True)

if __name__=='__main__':
    selected = profiles()
    names=sys.argv[1:]
    if names: selected={k:v for k,v in selected.items() if k in names}
    run(selected)
