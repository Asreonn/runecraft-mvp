#!/usr/bin/env python3
"""Bounded seeded v2 single/pair/triple and K1-K6 native fixtures, no balance writes."""
import argparse, json, os, sys, hashlib, statistics
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
ROOT=Path(__file__).resolve().parents[1]
sys.path[:0]=[str(ROOT/'tools'), str(ROOT/'rules/python')]
from balance_combat import LOCK, run_probe, project_output, write_csv
from craft_target import quote, tower_stones, layout
from resolver import Node

def cases_for(mode,seeds,dt):
    recipes={k:[Node('electric',3).to_json() for _ in range(6)] for k in ['plain','stone','water','poison','light']}
    for k in ['stone','water','poison','light']: recipes[k][0]=Node(k,3).to_json()
    recipes['wrong']=[Node('fire',3).to_json() for _ in range(6)]
    recipes['right']=[Node(k,3).to_json() for k in ['stone','poison','water','ice','electric','electric']]
    recipes['deep']=layout('C',4,3,'chain','synergy',host_grade=4)['recipes']
    mana=max(quote(v)[0] for v in recipes.values()); stones=tower_stones(6)
    plans=[]
    def add(seed,name,army,lay,wave=11,waves=1,caps=False):
        rr=recipes[lay]
        c=dict(id=f'{seed}-{name}-{lay}',seed=seed,map_index=1,start_wave=wave,wave_cap=waves,wave_seconds=600,
               dt=dt,ladder=[1.0],mix='natural',layout=lay,pair_id=f'{seed}-{name}',
               mana_budget=mana,stone_budget=stones,quote_mana=quote(rr)[0],quote_stones=tower_stones(len(rr)),
               recipes=rr,towers=len(rr),graft_nodes=sum(Node.from_json(r).size()-1 for r in rr),
               phase20=True,phase20_part='layers' if lay!='deep' else 'matrix',host_grade=3,enforce_caps=caps)
        # Deep host grade is fixed too; avoid unused-wallet fill.
        if lay=='deep': c.update(phase20_part='layers',host_grade=4)
        if army is not None:c['army']=army
        plans.append(c)
    for seed in seeds:
        if mode=='targeted':
            for kind in ['normal','fast','brute','shielded','mage','support','boss']:
                add(seed,'single_'+kind,[kind]*(2 if kind=='boss' else 12),'plain')
            base=['normal']*24
            armies={'control':base,'mage':base[:6]+['mage']+base[6:],
                'shielded':['shielded']*2+base,'support':base[:6]+['support']+base[6:],
                'mage_shielded':['shielded']*2+base[:6]+['mage']+base[6:],
                'mage_support':base[:6]+['mage','support']+base[6:],
                'shielded_support':['shielded']*2+base[:6]+['support']+base[6:],
                'triple':['shielded']*2+base[:6]+['mage','support']+base[6:],
                'armored':['brute']*24,'resistant':['boss']*2+['brute']*12}
            for name,army in armies.items():
                lays={'control':['plain'],'mage':['plain'],'shielded':['plain','stone'],
                    'support':['plain','poison'],'mage_shielded':['plain'],'mage_support':['plain'],
                    'shielded_support':['plain'],'triple':['wrong','right'],
                    'armored':['plain','stone'],'resistant':['plain','water','light']}[name]
                for lay in lays:add(seed,name,army,lay)
        else:
            for camp in range(1,7):
                for lay in ['plain','deep']:add(seed,f'camp{camp}',None,lay,wave=camp*5-4,waves=5,caps=True)
    return plans

def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--out',required=True);ap.add_argument('--mode',choices=['targeted','camps'],default='targeted');ap.add_argument('--seeds',default='3,7,11,19,23');ap.add_argument('--dt',type=float,default=.05);ap.add_argument('--jobs',type=int,default=3);ap.add_argument('--resume',action='store_true');a=ap.parse_args()
    if not 1<=a.jobs<=3:ap.error('1..3 slots')
    out=project_output(a.out);cases=cases_for(a.mode,[int(s) for s in a.seeds.split(',')],a.dt)
    meta=dict(mode=a.mode,dt=a.dt,override=os.environ.get('RUNECRAFT_BALANCE_OVERRIDE',''),complete=False,
              limits=['Funded fixed-grade combat fixtures, not naturally affordable campaign strategies.','Solo archetype calibration bypasses special caps explicitly; camp fixtures enforce caps.','Each measured wave ends on real clear/loss/champion leak/600 simulated seconds.'])
    (out/'manifest.json').write_text(json.dumps(dict(metadata=meta,cases=cases),indent=2))
    locks=[LOCK]+[LOCK.with_name(f'sim_slot{i}.lock') for i in range(2,a.jobs+1)]
    def one(i):
        rows=[]
        for start in range(i,len(cases),a.jobs):
            case=cases[start];folder=out/f'case{start:03d}';target=folder/'enemy.json'
            cached=json.loads(target.read_text()) if a.resume and target.exists() else None
            if cached and cached.get('metadata',{}).get('complete') and cached.get('metadata',{}).get('override')==meta['override'] and all(cached['rows'][0].get(k)==v for k,v in case.items()):r=cached
            else:r=run_probe('tools/phase2_enemy_probe.gd',dict(metadata=meta,cases=[case]),folder,'enemy',1200,locks[i])
            row=r['rows'][0]
            if not row.get('affordable') or not row.get('rungs'):raise ValueError(case['id'])
            print(case['id'],row['rungs'][0]['castle_hp'],row['rungs'][0]['complete_band'],flush=True);rows.append(row)
        return rows
    with ThreadPoolExecutor(max_workers=a.jobs) as pool: rows=[r for rs in pool.map(one,range(a.jobs)) for r in rs]
    order={c['id']:i for i,c in enumerate(cases)};rows.sort(key=lambda r:order[r['id']])
    meta['complete']=len(rows)==len(cases)
    (out/'enemy.json').write_text(json.dumps(dict(metadata=meta,rows=rows),indent=2))
    flat=[dict(id=r['id'],seed=r['seed'],layout=r['layout'],pair_id=r['pair_id'],**{k:r['rungs'][0][k] for k in ['complete_band','castle_hp','leaked','kills','damage_real','duration_s','haste_seconds','actor_seconds','active_peak','support_healed','support_heal_suppressed','spent_mana','spent_stones']}) for r in rows]
    write_csv(flat,out/'summary.csv');print(json.dumps(dict(cases=len(rows),complete=meta['complete'])))
if __name__=='__main__':main()
