import bench,json,shutil,time
from pathlib import Path
archive=bench.RUNS/'incomplete_240s'; archive.mkdir(exist_ok=True)
fix=[]
for p in (bench.RUNS/'waves').glob('*/*.json'):
 if p.name.endswith(('.input.json','.meta.json')):continue
 d=json.loads(p.read_text())
 if d.get('complete_wave'):continue
 profile=p.parent.name
 stem=p.stem;stage=int(stem[1:3]);rid=stem[4:-3];n=int(stem[-1])
 for old in p.parent.glob(stem+'.*'):
  dest=archive/profile/old.name;dest.parent.mkdir(exist_ok=True);shutil.move(str(old),dest)
 fix.append((profile,d['experiment']['spec'],rid,n,stage,'waves'))
for job in fix:print(bench.one(job),flush=True)
print('repaired',len(fix))
