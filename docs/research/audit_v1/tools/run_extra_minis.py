import json,os,subprocess
from pathlib import Path
root=Path(__file__).resolve().parent; folder=root/'runs'/'ice_experiments'
profiles={
 'mini_volcano_ice':[{'recipe':'fire5{fire_hit:[volcano5{lava_blob:[ice5]}]}','at':8,'class':'volley'}],
 'mini_golem_ice':[{'recipe':'electric5{electric_hit:[golem5{golem_punch:[ice5]}]}','at':8,'class':'volley'}],
 'mini_hive_ice':[{'recipe':'electric5{electric_hit:[hive5{beetle_bite:[ice5]}]}','at':8,'class':'volley'}],
}
items=[]
for name,towers in profiles.items():
 for wave in [3,8,13,20]:
  exp={'world':'classic','seed':3,'duration':100,'warmup':0,'speed':3,'enemies':{'mode':'waves','from':wave,'break':3},'towers':towers}
  ep=folder/f'{name}-w{wave}.input.json';ep.write_text(json.dumps(exp,separators=(',',':')))
  op=folder/f'{name}-w{wave}.json';lp=folder/f'{name}-w{wave}.log'
  cmd=['timeout','150s','godot','--headless','--fixed-fps','60','--path',str(root/'repo'),'--script',str(root/'sandbox_ice_audit.gd'),'--','--exp',str(ep),'--world','classic','--seed','3','--out',str(op)]
  items.append((ep.stem,cmd,lp,op))
env=os.environ.copy()
for key,sub in [('XDG_DATA_HOME','userdata'),('XDG_CONFIG_HOME','config'),('XDG_CACHE_HOME','cache')]:
 p=folder/sub;p.mkdir(parents=True,exist_ok=True);env[key]=str(p)
running=[];fails=[];done=0
while items or running:
 while items and len(running)<3:
  name,cmd,lp,op=items.pop(0);log=open(lp,'w');proc=subprocess.Popen(cmd,cwd=root,env=env,stdout=log,stderr=subprocess.STDOUT);running.append((name,proc,log,op));print(f'START {name} pid={proc.pid}',flush=True)
 name,proc,log,op=running.pop(0);rc=proc.wait();log.close();done+=1
 if rc or not Path(op).exists():fails.append((name,rc));print(f'FAIL {name} pid={proc.pid} rc={rc}',flush=True)
 else:print(f'DONE {name} pid={proc.pid} ({done}/12)',flush=True)
print(f'EXTRA_MINIS_COMPLETE done={done-len(fails)} failed={len(fails)} failures={fails}',flush=True)
