"""Finite, deterministic measurement batch; all writable state stays in the task."""
from pathlib import Path
import os, json, subprocess, concurrent.futures, argparse, time
ROOT=Path(__file__).resolve().parents[1]
REPO=ROOT/'repo'
p=argparse.ArgumentParser();p.add_argument('--tag',required=True);p.add_argument('--seeds',default='3,17,42');p.add_argument('--investments',default='0,1,2,3');p.add_argument('--jobs',type=int,default=3);p.add_argument('extra',nargs=argparse.REMAINDER);a=p.parse_args()
extra=a.extra[1:] if a.extra[:1]==['--'] else a.extra
cases=[(int(s),int(i)) for s in a.seeds.split(',') for i in a.investments.split(',')]
def run(case):
 seed,inv=case;name=f'{a.tag}-s{seed}-i{inv}';out=ROOT/'runs'/f'{name}.json';log=out.with_suffix('.log')
 env=os.environ.copy();env.update(XDG_DATA_HOME=str(ROOT/'runs'/'userdata'/name),XDG_CONFIG_HOME=str(ROOT/'runs'/'xdg-config'),XDG_CACHE_HOME=str(ROOT/'runs'/'xdg-cache'),GODOT_SILENCE_ROOT_WARNING='1')
 cmd=['godot','--headless','--path',str(REPO),'--script','res://tools/econ_bot.gd','--','--world','classic','--seed',str(seed),'--investments',str(inv),'--out',str(out),*extra]
 t=time.monotonic()
 with log.open('w') as f: result=subprocess.run(cmd,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=900)
 text=log.read_text();invalid=any(s in text for s in ['SCRIPT ERROR:','Parse Error:','BOT_INVALID','BOT_TIMEOUT'])
 if result.returncode or invalid or not out.exists():return {'name':name,'ok':False,'exit':result.returncode,'seconds':round(time.monotonic()-t,2)}
 r=json.loads(out.read_text());rows=r['waves'];w=rows[-1]
 return {'name':name,'ok':True,'completed':len(rows)-int(w['lost']),'lost':r['lost_wave'],'gross':round(w['cumulative_gross'],2),'rune_income':round(w['cumulative_rune_income'],2),'hp':w['hp'],'bought':len(r['mana_investments']),'seconds':round(time.monotonic()-t,2)}
with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
 results=[]
 for r in pool.map(run,cases):
  results.append(r);print(json.dumps(r),flush=True)
(ROOT/'runs'/f'{a.tag}-summary.json').write_text(json.dumps(results,indent=2)+'\n')
raise SystemExit(int(any(not r['ok'] for r in results)))
