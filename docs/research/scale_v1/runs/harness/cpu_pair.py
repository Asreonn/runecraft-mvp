"""Run after all sandbox workers finish; serial paired CPU-only reference."""
import json
import os
from pathlib import Path
import statistics
import subprocess
import time

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'runs/performance'
OUT.mkdir(exist_ok=True)
env={**os.environ,'XDG_CONFIG_HOME':str(ROOT/'runs/environment/config'),
     'XDG_DATA_HOME':str(ROOT/'runs/environment/data'),'XDG_CACHE_HOME':str(ROOT/'runs/environment/cache')}
data={'baseline':[],'candidate':[]}
for repeat in range(1,4):
    # Alternate which variant is first to reduce monotonic clock/temperature bias.
    order=['baseline','candidate'] if repeat%2 else ['candidate','baseline']
    for variant in order:
        project=ROOT/'runs/copies'/('pristine' if variant=='baseline' else 'candidate')
        dest=OUT/f'{variant}_{repeat}.json'
        cmd=['godot','--headless','--path',str(project),'--resolution','1920x1080',
             '--script','res://tools/stress_probe.gd','--','--world','large','--seed','3','--out',str(dest)]
        start=time.monotonic()
        with (OUT/f'{variant}_{repeat}.log').open('w') as f:
            proc=subprocess.run(cmd,stdout=f,stderr=subprocess.STDOUT,env=env,timeout=120)
        (OUT/f'{variant}_{repeat}.meta.json').write_text(json.dumps({'command':cmd,'returncode':proc.returncode,'wall_s':time.monotonic()-start},indent=2))
        d=json.loads(dest.read_text())
        assert proc.returncode==0 and d['frames']>0 and d['towers']==14
        data[variant].append(d)
        print(variant,repeat,{k:d[k] for k in ['fps','frame_ms_p95','frame_ms_max','enemies_max','draw_calls']},flush=True)
summary={}
for variant,ds in data.items():
    summary[variant]={k:statistics.median(d[k] for d in ds) for k in ds[0] if isinstance(ds[0][k],(int,float))}
    summary[variant]['frame_ms_max_worst']=max(d['frame_ms_max'] for d in ds)
    summary[variant]['display']='headless'
    project=ROOT/'runs/copies'/('pristine' if variant=='baseline' else 'candidate')
    dest=OUT/f'{variant}_telemetry.json'
    cmd=['godot','--headless','--path',str(project),'--resolution','1920x1080','--script',str(ROOT/'runs/harness/stress_observer.gd'),'--','--world','large','--seed','3','--out',str(dest)]
    with (OUT/f'{variant}_telemetry.log').open('w') as f:
        proc=subprocess.run(cmd,stdout=f,stderr=subprocess.STDOUT,env=env,timeout=120)
    assert proc.returncode==0
    d=json.loads(dest.read_text())
    assert d['display']=='headless' and d['towers']==14
    for k in ['projectiles_movers_peak','projectiles_movers_avg','frustum_enemies_peak','frustum_movers_peak','renderer','enemies_avg','wave_state','wave_reached','castle_hp']:
        summary[variant][k]=d[k]
    (OUT/f'{variant}_telemetry.meta.json').write_text(json.dumps({'command':cmd,'returncode':proc.returncode},indent=2))
(OUT/'summary.json').write_text(json.dumps(summary,indent=2))
