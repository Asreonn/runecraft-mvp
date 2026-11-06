#!/usr/bin/env python3
"""Controlled native blessing and four-curse comparison; funded wallet, no exploration claim."""
from pathlib import Path
import argparse,json,os,sys,hashlib
from concurrent.futures import ThreadPoolExecutor
ROOT=next(p for p in Path(__file__).resolve().parents if (p/'project.godot').exists())
sys.path[:0]=[str(ROOT/'tools'),str(ROOT/'rules/python')]
from balance_combat import LOCK,project_output,run_probe,write_csv
from phase2_counters import unexpected_errors
CURSES=('','greed','heavy_magic','sealed_bag','fragile_throne')
RECIPE='electric5{chain:[fire3:fire_trail{fire_trail:[ice3:freeze{freeze:[water3:push]}]}]}'
def cases(seeds,dt,wave,cap):
 from craft_target import quote,tower_stones
 from resolver import parse
 recipes=[parse(RECIPE).to_json() for _ in range(4)]
 mana,_=quote(recipes);stones=tower_stones(4)
 out=[]
 for seed in seeds:
  for layout in ['baseline','blessing','greed','heavy_magic','sealed_bag','fragile_throne']:
   out.append(dict(id=f'{seed}-{layout}',seed=seed,mix='natural',layout=layout,curse=layout if layout in CURSES else '',pair_id=str(seed),map_index=1,start_wave=wave,wave_cap=cap,wave_seconds=1200,dt=dt,ladder=[1.0],mana_budget=mana,stone_budget=stones,quote_mana=mana,quote_stones=stones,recipes=recipes,towers=4,graft_nodes=12,host_grade=5,phase20=True,phase20_part='layers'))
 return out
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--out',required=True);p.add_argument('--override',required=True,type=Path);p.add_argument('--seeds',default='3,7,11,19,23');p.add_argument('--dt',type=float,default=.05);p.add_argument('--wave',type=int,default=16);p.add_argument('--wave-cap',type=int,default=5);p.add_argument('--jobs',type=int,default=3);p.add_argument('--timeout',type=int,default=1800);p.add_argument('--manifest-only',action='store_true');a=p.parse_args()
 if a.jobs not in [1,2,3]:p.error('jobs must be1..3')
 if not 0<a.dt<=.05 or not 1<=a.wave_cap<=5:p.error('invalid step or band')
 override=a.override.resolve()
 if not override.is_relative_to(ROOT.parent) or not override.is_file():p.error('override must be in task')
 os.environ['RUNECRAFT_BALANCE_OVERRIDE']=str(override)
 out=project_output(a.out);planned=cases([int(s)for s in a.seeds.split(',')],a.dt,a.wave,a.wave_cap)
 meta=dict(schema=1,dt=a.dt,override_sha256=hashlib.sha256(override.read_bytes()).hexdigest(),budget='funded equal wallet: four G5-root three-layer measured synergies; no campaign affordability claim',limits=['Only one first core root blessed with native rl.bless; chosen curse forced via native apply_curse for causal comparison.','Natural altar finding/curse RNG is separately observed in profile logs.','No combat reinvestment; future G1/graft prices and capacity/maxHP are actual native state, not invented battle costs.'])
 (out/'manifest.json').write_text(json.dumps(dict(metadata=meta,cases=planned),indent=2))
 if a.manifest_only:return
 locks=[LOCK]+[LOCK.with_name(f'sim_slot{i}.lock')for i in range(2,a.jobs+1)]
 def shard(i):
  rows=[];part=planned[i::a.jobs]
  for off in range(0,len(part),3):
   r=run_probe('res://tools/phase2_altar_probe.gd',dict(metadata=meta,cases=part[off:off+3]),out/f'shard{i}'/f'batch{off//3}','altar',a.timeout,lock=locks[i])
   fatal=unexpected_errors(r['metadata'].get('runtime_errors',[]))
   if fatal:raise RuntimeError(str(fatal))
   rows.extend(r['rows'])
  return rows
 with ThreadPoolExecutor(max_workers=a.jobs)as pool:rows=[row for chunk in pool.map(shard,range(a.jobs))for row in chunk]
 order={c['id']:i for i,c in enumerate(planned)};rows.sort(key=lambda r:order[r['id']]);summary=[]
 for row in rows:
  if not row['affordable'] or len(row['rungs'])!=1:raise ValueError('missing funded normal-HP rung')
  r=row['rungs'][0]
  if r['host_grades']!=[5]*4:raise ValueError('host grades changed')
  summary.append(dict(id=row['id'],seed=row['seed'],layout=row['layout'],complete_band=r['complete_band'],castle_hp=r['castle_hp'],leaked=r['leaked'],duration_s=r['duration_s'],damage_real=r['damage_real'],spent_mana=r['spent_mana'],spent_stones=r['spent_stones'],altar=r['altar'],cells=[x['cell']for x in row['purchases']]))
 for seed in {r['seed']for r in summary}:
  group=[r for r in summary if r['seed']==seed];base=next(r for r in group if r['layout']=='baseline')
  if any(r['cells']!=base['cells']for r in group):raise ValueError('unpaired altar placement')
 (out/'altar.json').write_text(json.dumps(dict(metadata=meta,rows=rows,summary=summary),indent=2));write_csv(summary,out/'summary.csv');print(json.dumps(dict(cases=len(rows),out=str(out/'altar.json'))))
if __name__=='__main__':main()
