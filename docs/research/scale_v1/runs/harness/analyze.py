import csv
import json
import math
from pathlib import Path
import statistics as st

RUNS=Path(__file__).resolve().parents[1]

def results(mode='waves'):
    out={}
    for folder in (RUNS/mode).iterdir():
        if not folder.is_dir():continue
        out[folder.name]={}
        for p in folder.glob('*.json'):
            if p.name.endswith(('.input.json','.meta.json')):continue
            d=json.loads(p.read_text())
            if mode=='waves' and not d.get('complete_wave'):continue
            out[folder.name][p.stem]=d
    return out

def hp_budget(d):
    stage=d['wave'];s=d['experiment']['spec'];count=math.floor(min(6+stage*2,34)*s['scale.enemy_count']+.5)
    hp=0
    for i in range(count):
        mult=1
        if stage>=2 and i%3==2:mult=.55
        if stage>=3 and i%5==4:mult=2.6
        hp+=mult
    if stage%5==0:hp+=12
    return hp*14*1.22**(stage-1)*s['scale.enemy_hp']

def compare(base,new):
    e0,e1=base['enemies'],new['enemies']; t0,t1=base['telemetry'],new['telemetry']
    def ratio(a,b):return a/b if b else None
    return {'kill_pp':100*(e1['killed']/e1['spawned']-e0['killed']/e0['spawned']),
            'coverage_pp':100*(new['damage']['real_total']/hp_budget(new)-base['damage']['real_total']/hp_budget(base)),
            'real_total_ratio':ratio(new['damage']['real_total'],base['damage']['real_total']),
            'dps_ratio':ratio(new['damage']['real_dps'],base['damage']['real_dps']),
            'roots_ratio':ratio(t1['root_timer_resets'],t0['root_timer_resets']),
            'root_rate_ratio':ratio(t1['root_timer_resets']/new['measured_s'],t0['root_timer_resets']/base['measured_s']),
            'density_ratio':ratio(t1['enemies_avg'],t0['enemies_avg']),
            'duration_ratio':new['measured_s']/base['measured_s']}

def summarize(all_results):
    base=all_results['baseline']; summary={};rows=[]
    for profile, data in all_results.items():
        comparisons={k:compare(base[k],d) for k,d in data.items() if k in base}
        if not comparisons:continue
        v=list(comparisons.values());recipes={}
        for key,c in comparisons.items():rows.append({'profile':profile,'case':key,**c})
        for recipe in sorted({k[4:-3] for k in comparisons}):
            rv=[c for k,c in comparisons.items() if k[4:-3]==recipe]
            recipes[recipe]={'kill_pp_mean':st.mean(c['kill_pp'] for c in rv),'coverage_pp_mean':st.mean(c['coverage_pp'] for c in rv),
                             'dps_ratio_median':st.median(c['dps_ratio'] for c in rv if c['dps_ratio'] is not None)}
        summary[profile]={'cases':len(v),'kill_mae_pp':st.mean(abs(c['kill_pp']) for c in v),
                          'kill_max_abs_pp':max(abs(c['kill_pp']) for c in v),
                          'coverage_mae_pp':st.mean(abs(c['coverage_pp']) for c in v),
                          'real_total_ratio_median':st.median(c['real_total_ratio'] for c in v if c['real_total_ratio'] is not None),
                          'dps_ratio_median':st.median(c['dps_ratio'] for c in v if c['dps_ratio'] is not None),
                          'roots_ratio_median':st.median(c['roots_ratio'] for c in v if c['roots_ratio'] is not None),
                          'root_rate_ratio_median':st.median(c['root_rate_ratio'] for c in v if c['root_rate_ratio'] is not None),
                          'density_ratio_median':st.median(c['density_ratio'] for c in v if c['density_ratio'] is not None),
                          'duration_ratio_median':st.median(c['duration_ratio'] for c in v),'recipes':recipes}
    (RUNS/'summary.json').write_text(json.dumps(summary,indent=2))
    with (RUNS/'comparisons.csv').open('w') as f:
        writer=csv.DictWriter(f,fieldnames=list(rows[0]));writer.writeheader();writer.writerows(rows)
    return summary

if __name__=='__main__':
    for name,d in summarize(results()).items():
        print(name,json.dumps({k:round(v,3) if isinstance(v,float) else v for k,v in d.items() if k!='recipes'}))
