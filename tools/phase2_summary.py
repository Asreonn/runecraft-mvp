#!/usr/bin/env python3
"""Summarize complete Phase 2 campaign runs without treating censoring as death."""
import argparse,json,statistics
from pathlib import Path

def summarize(folder):
    rows=[]
    for p in sorted(Path(folder).glob('*.json')):
        if p.name in ('summary.json','receipt.json'):continue
        r=json.loads(p.read_text())
        if not r.get('complete') or not r.get('waves'):continue
        w=r['waves'][-1];m1=[x for x in r['waves'] if x['map']==1]
        stones_earned=sum(x['earned']['stones'] for x in m1);stones_spent=sum(x['spent']['stones'] for x in m1)
        over=[]
        for i,x in enumerate(m1):
            if i>=2:
                income=sum(y['earned']['mana'] for y in m1[i-2:i+1])
                over.append(x['wallet_end']['mana']>income)
        deep=max((sum(t.get('depth',0)>=3 for t in x.get('setup',[])) for x in m1),default=0)
        map_wins=sorted({x['map'] for x in r['waves'] if x['phase']=='travel'})
        target=(r['stop']=='castle_lost' and ((r['profile']=='novice' and w['map']==1 and w['camp'] in (2,3)) or (r['profile']=='average' and w['map']==1) or (r['profile']=='expert' and w['map']==2 and 1 in map_wins)))
        rows.append({'profile':r['profile'],'seed':r['seed'],'dt':r['dt'],'stop':r['stop'],'map':w['map'],'camp':w['camp'],'wave':w['wave'],'hp':w['castle_hp'],'maps_won':map_wins,'difficulty_target_met':target,'m1_stone_spend_share':stones_spent/stones_earned if stones_earned else None,'m1_stones_earned':stones_earned,'m1_stones_spent':stones_spent,'m1_bank_over_three_wave_income_count':sum(over),'m1_bank_windows':len(over),'m1_max_deep_towers':deep,'structure_choices':sum(a.get('kind')=='choose' for a in r.get('purchases',[])),'path':str(p)})
    return rows

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('folder');p.add_argument('--out');a=p.parse_args();rows=summarize(a.folder)
    if a.out:Path(a.out).write_text(json.dumps(rows,indent=2)+'\n')
    for profile in ('novice','average','expert'):
        rs=[r for r in rows if r['profile']==profile]
        print(profile, 'n='+str(len(rs)), 'target='+str(sum(r['difficulty_target_met'] for r in rs)), [(r['seed'],r['stop'],r['map'],r['wave']) for r in rs])
        if rs:print('  mean wave',round(statistics.mean(30*(r['map']-1)+r['wave'] for r in rs),2),'stone spend shares',[round(r['m1_stone_spend_share'],3) if r['m1_stone_spend_share'] is not None else None for r in rs],'deep',[r['m1_max_deep_towers'] for r in rs],'structure_choices',[r['structure_choices'] for r in rs])
if __name__=='__main__':main()
