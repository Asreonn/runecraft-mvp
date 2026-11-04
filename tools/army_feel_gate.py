#!/usr/bin/env python3
"""Validate measured AP contracts, never quietly call unmet combo goals a pass."""
import argparse
import hashlib
import json
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('--waves',default='after-waves.json');p.add_argument('--combos',default='combo-final.json');a=p.parse_args()
root=Path(__file__).resolve().parents[1]/'tests/artifacts/army_balance'
w=json.loads((root/a.waves).read_text());old=json.loads((root/'before-waves.json').read_text())
project=Path(__file__).resolve().parents[1]
spec_sha=hashlib.sha256((project/'data/rune_mechanics_v1.json').read_bytes()).hexdigest()
assert w['source_unchanged'] and w['source_hashes']['res://data/rune_mechanics_v1.json']==spec_sha
assert len(w['rows'])==24
for n,o in zip(w['rows'],old['rows']):
 assert (n['wave'],n['archetype'])==(o['wave'],o['archetype'])
 assert n['complete'] and n['killed']+n['leaked']==n['total']
 assert 1.45<=n['total']/o['total']<=1.55
 assert n['process_ms_p95']<=16.7,('CPU budget exceeded',n)
 if n['wave']>=15:assert n['alive_peak']>=o['alive_peak']*1.25
 if n['archetype']=='field' and n['wave']>=15:assert n['field_targets_per_tick']>=2.5
c=json.loads((root/a.combos).read_text());assert c['metadata']['complete']
assert c['metadata']['spec_source_unchanged'] and c['metadata']['runtime_source_unchanged']
assert c['metadata']['spec_sha256']==spec_sha
af2=[r for r in c['rows'] if any('AF2' in s for s in r['sources'])]
assert af2 and all(r['meaningful'] and r['combo']['stats'].get('field.hit',0)>0 for r in af2)
assert len(c['rows'])>=240
zero=[r['id'] for r in c['rows'] if r['has_graft'] and r['unchanged']]
under=[r['id'] for r in c['rows'] if r['has_graft'] and not r['meaningful']]
large=json.loads((root/'after-large-waves.json').read_text())
assert len(large['rows'])==24 and large['source_unchanged']
assert large['source_hashes']['res://data/rune_mechanics_v1.json']==spec_sha
large_p95=max(r['process_ms_p95'] for r in large['rows'])
large_peak=max(r['process_ms_peak'] for r in large['rows'])
result={'classic_measured_contracts':'PASS','wave_rows':len(w['rows']),'af2_rows':len(af2),'combo_rows':len(c['rows']),
 'combo_under_bar':len(under),'combo_zero':len(zero),'all_combos_meaningful':not under,
 'large_process_ms_p95_max':large_p95,'large_process_ms_peak':large_peak,
 'large_cpu_budget_ms':16.7,'large_cpu_budget_met':large_p95<=16.7,
 'all_requested_targets_met':not under and large_p95<=16.7,
 'note':'Classic contracts passing does not mean every graft or the large-map CPU budget passes; see explicit fields.','under_bar_ids':under,'zero_ids':zero}
(root/'feel-gate.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({k:v for k,v in result.items() if not k.endswith('_ids')},ensure_ascii=False))
