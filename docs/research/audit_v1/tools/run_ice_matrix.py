import json, os, subprocess, time
from pathlib import Path
root=Path(__file__).resolve().parent
run=root/'runs'/'ice_experiments'
starts=[3,8,13,20]
profiles=[]
for grade in range(1,6): profiles.append((f'ice{grade}',[{'recipe':f'ice{grade}','at':8,'class':'volley'}]))
profiles += [
 ('ice5_freeze_electric3',[{'recipe':'ice5{freeze:[electric3]}','at':8,'class':'volley'}]),
 ('ice5_shards_electric3',[{'recipe':'ice5{ice_shards:[electric3]}','at':8,'class':'volley'}]),
 ('ice5_user_nested',[{'recipe':'ice5{ice_shards:[electric3{chain:[ice3]}]}','at':8,'class':'volley'}]),
 ('fire_ice_donor',[{'recipe':'fire5{fire_hit:[ice5]}','at':8,'class':'volley'}]),
 ('electric_ice_donor',[{'recipe':'electric5{electric_hit:[ice5]}','at':8,'class':'volley'}]),
 ('volcano_ice_donor',[{'recipe':'volcano5{lava_blob:[ice5]}','at':8,'class':'volley'}]),
 ('golem_ice_mini',[{'recipe':'golem5{golem_punch:[ice5]}','at':8,'class':'volley'}]),
 ('hive_ice_mini',[{'recipe':'hive5{beetle_bite:[ice5]}','at':8,'class':'volley'}]),
 ('ice5_focus',[{'recipe':'ice5','at':8,'class':'focus'}]),
 ('ice5_dual',[{'recipe':'ice5','at':6,'class':'volley'},{'recipe':'ice5','at':12,'class':'volley'}]),
 ('ice5_plus_electric',[{'recipe':'ice5','at':6,'class':'volley'},{'recipe':'electric5{electric_hit:[ice5]}','at':12,'class':'volley'}]),
]
# Exact experiment JSONs, stdout/stderr logs and result JSONs all remain under runs/.
for name,towers in profiles:
 for start in starts:
  exp={'world':'classic','seed':3,'duration':100,'warmup':0,'speed':3,'enemies':{'mode':'waves','from':start,'break':3},'towers':towers}
  ep=run/f'{name}-w{start}.input.json'; op=run/f'{name}-w{start}.json'; lp=run/f'{name}-w{start}.log'
  ep.write_text(json.dumps(exp,separators=(',',':')))
  exp['_out']=str(op); exp['_log']=str(lp)
# bounded concurrent processes; each has its own timeout and exact PID is joined with wait().
items=[]
for ep in sorted(run.glob('*.input.json')):
 stem=ep.name[:-len('.input.json')]; op=str(run/f'{stem}.json'); lp=str(run/f'{stem}.log')
 # all CLI options are passed to Godot; the experiments remain unmodified on disk.
 cmd=['timeout','150s','godot','--headless','--fixed-fps','60','--path',str(root/'repo'),'--script',str(root/'sandbox_ice_audit.gd'),'--','--exp',str(ep),'--world','classic','--seed','3','--out',op]
 items.append((ep.stem,cmd,lp,op))
env=os.environ.copy()
for key,sub in [('XDG_DATA_HOME','userdata'),('XDG_CONFIG_HOME','config'),('XDG_CACHE_HOME','cache')]:
 p=run/sub;p.mkdir(parents=True,exist_ok=True);env[key]=str(p)
running=[]; failed=[]; done=0
while items or running:
 while items and len(running)<4:
  name,cmd,lp,op=items.pop(0)
  log=open(lp,'w')
  proc=subprocess.Popen(cmd,cwd=root,env=env,stdout=log,stderr=subprocess.STDOUT)
  running.append((name,proc,log,op))
  print(f'START {name} pid={proc.pid}',flush=True)
 # join one concrete PID; the timeout wrapper bounds every Godot process.
 name,proc,log,op=running.pop(0)
 rc=proc.wait();log.close();done+=1
 if rc!=0 or not Path(op).is_file():
  failed.append((name,rc));print(f'FAIL {name} pid={proc.pid} rc={rc}',flush=True)
 else: print(f'DONE {name} pid={proc.pid} ({done}/{len(items)+len(running)+done})',flush=True)
print(f'MATRIX_COMPLETE done={done-len(failed)} failed={len(failed)} failures={failed}',flush=True)
