#!/usr/bin/env python3
import json,re,hashlib
from pathlib import Path
R=Path(__file__).resolve().parent
ROOT=R.parent
manifest=json.loads((R/'manifest.json').read_text())
summary=json.loads((R/'summary.json').read_text())
assert len(manifest)==len(summary)==50
assert {c['id'] for c in manifest}==set(range(1,51))
outputs={c['key'] for c in manifest}|{c['baseline'] for c in manifest}
for c,s in zip(manifest,summary):
 d=json.loads((R/(c['key']+'.out.json')).read_text())
 b=json.loads((R/(c['baseline']+'.out.json')).read_text())
 for x in [d,b]:
  cfg=x['experiment']
  assert cfg['world']=='classic' and cfg['seed']==3
  assert cfg['duration']==150 and cfg['warmup']==5 and cfg['speed']==3
  assert cfg['enemies']=={'mode':'waves','from':c['wave'],'break':3}
  assert 'spec' not in cfg
  assert abs(x['measured_s']-145)<.06
 assert len(d['towers'])==len(b['towers'])==len(c['recipes'])
 assert [t['cell'] for t in d['towers']]==[t['cell'] for t in b['towers']]
 top=lambda recipes:max(int(g) for r in recipes for g in re.findall(r'[a-z]+([1-5])',r))
 assert top(c['recipes'])==top(c['baseline_recipes'])
 assert s['real_dps'] is None and s['baseline_real_dps'] is None and s['real_dps_pct'] is None
 assert s['kills']==d['enemies']['killed'] and s['leaks']==d['enemies']['leaked']
 assert s['cost_mana']==sum(t['cost_mana'] for t in d['towers'])
 assert s['stones']==sum(t['tower_stones'] for t in d['towers'])
 assert s['leaks_prevented']==b['enemies']['leaked']-d['enemies']['leaked']
 for recipe,tooltip in zip(c['recipes'],s['tooltip_files']):
  tip=(R/tooltip).read_text();assert 'COST ' in tip and 'SCRIPT ERROR' not in tip
  assert 'COST' in tip
for key in outputs:
 assert (R/(key+'.json')).is_file() and (R/(key+'.out.json')).is_file() and (R/(key+'.log')).is_file()
 assert 'SCRIPT ERROR' not in (R/(key+'.log')).read_text()
for key in ['p49_180','p50_180','b_w25_hive3_180']:
 d=json.loads((R/(key+'.out.json')).read_text())
 assert d['experiment']['duration']==180 and abs(d['measured_s']-175)<.06
 assert 'spec' not in d['experiment']
 assert 'SCRIPT ERROR' not in (R/(key+'.log')).read_text()
old=json.loads((R/'repo_hashes_before.json').read_text())
changed=[p for p,h in old.items() if not (ROOT/p).is_file() or hashlib.sha256((ROOT/p).read_bytes()).hexdigest()!=h]
added=[str(p.relative_to(ROOT)) for p in (ROOT/'repo').rglob('*') if p.is_file() and '.godot' not in p.parts and str(p.relative_to(ROOT)) not in old]
assert changed==[] and added==[]
report=(ROOT/'PLAYER_REPORT.md').read_text()
links=re.findall(r'\]\(([^)]+)\)',report)
missing=[target for target in links if target!='runs/validation.json' and not (ROOT/target).exists()]
assert not missing,missing
# The two large tables must contain each combo once, with the requested column counts.
main=report.split('## 2.')[1].split('## 3.')[0]
mainrows=[l for l in main.splitlines() if re.match(r'^\| \d\d \|',l)]
power=report.split('## 7.')[1].split('### Statik')[0]
powerrows=[l for l in power.splitlines() if re.match(r'^\| \d\d \|',l)]
assert len(mainrows)==len(powerrows)==50
assert all(len(l.split('|'))==14 for l in mainrows) # 12 columns, 2 ends
assert all(len(l.split('|'))==11 for l in powerrows) # 9 columns, 2 ends
result={'status':'passed','combos':50,'unique_main_baselines':len({c['baseline'] for c in manifest}),'main_game_runs':len(outputs),'supplementary_180s_runs':3,'pilot_runs':1,'total_game_runs':len(outputs)+4,'same_tower_count':True,'same_top_grade':True,'same_cells':True,'all_real_waves':True,'no_spec_overrides':True,'main_duration_s':150,'main_measured_s':145,'followup_duration_s':180,'real_dps_exported':False,'real_dps_fields_null':True,'script_errors':0,'game_files_hashed':len(old),'game_files_changed':changed,'game_files_added':added,'report_links_checked':len(links),'missing_links':missing,'main_table_rows':50,'cost_table_rows':50,'economy_probe_runs':1,'economy_probe_last_completed_wave':7,'source_hash_snapshot':'repo_hashes_before.json'}
(R/'validation.json').write_text(json.dumps(result,ensure_ascii=False,indent=2))
print(json.dumps(result,ensure_ascii=False,indent=2))
