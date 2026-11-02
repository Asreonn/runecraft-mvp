import bench,json,subprocess,os,hashlib
from pathlib import Path
v=bench.RUNS/'validation';v.mkdir(exist_ok=True)
checks=[]
def equivalent(a,b):
 if isinstance(a,dict) and isinstance(b,dict):
  return a.keys()==b.keys() and all(equivalent(a[k],b[k]) for k in a)
 if isinstance(a,list) and isinstance(b,list):
  return len(a)==len(b) and all(equivalent(x,y) for x,y in zip(a,b))
 if isinstance(a,(int,float)) and isinstance(b,(int,float)):
  return abs(a-b)<=1e-9
 return a==b

def gameplay_equal(a,b):
 a=json.loads(json.dumps(a));b=json.loads(json.dumps(b))
 a['experiment'].pop('duration',None);b['experiment'].pop('duration',None)
 return equivalent(a,b)
for profile,rid,n,stage in [('baseline','fire3',1,3),('compensated40','poison3',3,8),('compensated40','user_combo',3,8)]:
 stem=f's{stage:02d}_{rid}_n{n}'
 ref=json.loads((bench.RUNS/'waves'/profile/(stem+'.json')).read_text())
 over=ref['experiment']['spec']
 replay='replay_'+profile
 result=bench.one((replay,over,rid,n,stage,'waves'))
 d=json.loads((bench.RUNS/'waves'/replay/(stem+'.json')).read_text())
 checks.append({'name':f'determinism {profile} {stem}','equal_json':ref==d,'gameplay_equal_abs_tol_1e_minus9':gameplay_equal(ref,d),'pass':gameplay_equal(ref,d),'result':result})
 if rid=='user_combo':continue
 e=ref['experiment'].copy();e['duration']=ref['measured_s']
 inp=v/(profile+'_'+stem+'.input.json');out=v/(profile+'_'+stem+'.stock.json');inp.write_text(json.dumps(e,indent=2))
 cmd=['godot','--headless','--fixed-fps','60','--path',str(bench.PROJECT),'--script','res://tools/sandbox.gd','--','--exp',str(inp),'--out',str(out),'--world','classic','--seed','3']
 with (v/(profile+'_'+stem+'.stock.log')).open('w') as f:
  process=subprocess.run(cmd,stdout=f,stderr=subprocess.STDOUT,timeout=150,env={**os.environ,'XDG_CONFIG_HOME':str(bench.RUNS/'environment/config'),'XDG_DATA_HOME':str(bench.RUNS/'environment/data')})
 stock=json.loads(out.read_text())
 same_counts=all(ref['enemies'][k]==stock['enemies'][k] for k in ['spawned','killed','leaked','alive_end'])
 diff=abs(stock['damage']['real_total']-ref['damage']['real_total'])
 checks.append({'name':f'observer vs stock {profile} {stem}','returncode':process.returncode,'same_counts':same_counts,'real_total_diff':diff,'pass':same_counts and diff<=.11})
manifest=json.loads((bench.RUNS/'source_manifest.json').read_text())
for project in ['repo','runs/copies/pristine','runs/copies/candidate']:
 changed=[rel for rel,h in manifest.items() if not (bench.ROOT/project/rel).is_file() or hashlib.sha256((bench.ROOT/project/rel).read_bytes()).hexdigest()!=h]
 checks.append({'name':project+' source hashes','changed':changed,'pass':changed==(['data/rune_mechanics_v1.json'] if project.endswith('candidate') else [])})
(v/'checks.json').write_text(json.dumps(checks,indent=2))
print(json.dumps(checks,indent=2))
