import json,math,hashlib,re
from pathlib import Path
import analyze,bench
r=analyze.results();primary={k:v for k,v in r.items() if not k.startswith('replay_')}
problems=[];profiles={};cases=0
for profile,data in primary.items():
 profiles[profile]={'cases':len(data),'overrides':next(iter(data.values()))['experiment']['spec']}
 for key,d in data.items():
  cases+=1;e=d['enemies']
  if not d['complete_wave'] or e['killed']+e['leaked']!=e['spawned'] or e['alive_end']!=0:problems.append([profile,key,'count conservation'])
  if d['damage']['real_total']>analyze.hp_budget(d)+1e-5:problems.append([profile,key,'HP budget'])
  if not math.isclose(d['damage']['real_dps'],d['damage']['real_total']/d['measured_s'],abs_tol=1e-8):problems.append([profile,key,'DPS'])
  meta=json.loads((bench.RUNS/'waves'/profile/(key+'.meta.json')).read_text())
  if meta['returncode']!=0:problems.append([profile,key,'exit'])
  log=(bench.RUNS/'waves'/profile/(key+'.log')).read_text()
  if re.search(r'SCRIPT ERROR|Parse Error|SANDBOX_ERROR|SANDBOX_WARN',log):problems.append([profile,key,'runtime diagnostic'])
checks=json.loads((bench.RUNS/'validation/checks.json').read_text())
if not all(c['pass'] for c in checks):problems.append('validation failure')
manifest=json.loads((bench.RUNS/'source_manifest.json').read_text());hashes={}
for project in ['repo','runs/copies/pristine','runs/copies/candidate']:
 changed=[p for p,h in manifest.items() if hashlib.sha256((bench.ROOT/project/p).read_bytes()).hexdigest()!=h]
 hashes[project]=changed
 if changed!=(['data/rune_mechanics_v1.json'] if project.endswith('candidate') else []):problems.append([project,'source drift'])
report=(bench.ROOT/'REPORT.md').read_text()
for target in re.findall(r'\]\(([^)]+)\)',report):
 if not target.startswith(('http:','https:')) and not (bench.ROOT/target).exists():problems.append(['report link',target])
result={'primary_complete_wave_cases':cases,'primary_profiles':len(primary),'stream_control_cases':20,'deterministic_replays':3,
        'all_counts_and_dps_valid':not problems,'source_changes':hashes,'problems':problems,
        'render_gpu_measurement_available':False,'cpu_stress_pairs':3,'cpu_telemetry_runs':2}
(bench.RUNS/'audit.json').write_text(json.dumps(result,indent=2))
(bench.RUNS/'experiment_profiles.json').write_text(json.dumps(profiles,indent=2))
print(json.dumps(result,indent=2));assert not problems
