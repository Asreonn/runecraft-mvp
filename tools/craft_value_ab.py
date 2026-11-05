#!/usr/bin/env python3
"""Equal-wallet, real purchase/craft and bounded real-wave experiments."""
import argparse
import json
from pathlib import Path
from balance_combat import run_probe, write_csv


def main():
    p = argparse.ArgumentParser(description=__doc__)
    m = p.add_mutually_exclusive_group(); m.add_argument('--quick', action='store_true'); m.add_argument('--full', action='store_true')
    p.add_argument('--timeout', type=int, default=1200); p.add_argument('--out', type=Path, required=True); p.add_argument('--limit', type=int, default=0); p.add_argument('--seconds', type=float, default=120)
    p.add_argument('--early-mana',type=int,default=4000); p.add_argument('--early-stones',type=int,default=100)
    p.add_argument('--mid-mana',type=int,default=12000); p.add_argument('--mid-stones',type=int,default=300)
    a = p.parse_args()
    if a.seconds <= 0 or a.limit < 0 or a.timeout <= 0: p.error("seconds/timeout must be positive and limit nonnegative")
    if min(a.early_mana,a.early_stones,a.mid_mana,a.mid_stones)<0: p.error('Budgets cannot be negative')
    root = Path(__file__).resolve().parents[1]
    intent = json.loads((root/'docs/sandbox/intent_combos/intent_combos.json').read_text())['builds']
    builds = [
        {'id':'A_plain_many','recipes':['fire1'],'repeat':True},
        {'id':'B_one_layer','recipes':['fire4{burn:[electric2:chain]}'],'repeat':True},
        {'id':'C_deep','recipes':['ice4{freeze:[fire4:fire_trail{fire_trail:[electric2:chain]}]}'],'repeat':True},
        {'id':'D_ice_spread','recipes':['ice3{freeze:[electric2:chain]}'],'repeat':True},
        {'id':'C_shallow','recipes':['ice4{freeze:[fire4:fire_trail]}'],'repeat':True},
        {'id':'C_shallow_plus_tower','recipes':['ice4{freeze:[fire4:fire_trail]}'],'repeat':True,'extra_plain':True},
        {'id':'B_plus_tower','recipes':['fire4{burn:[electric2:chain]}'],'repeat':True,'extra_plain':True},
    ] + [{'id':'intent_'+b['id'],'recipes':b['towers'],'repeat':False} for b in intent]
    cases = []
    for map_index in ([1,2,3] if a.full else [1]):
        for wave,mana,stones in [(5,a.early_mana,a.early_stones),(15,a.mid_mana,a.mid_stones)]:
            for b in builds:
                cases.append(dict(b,map_index=map_index,wave=wave,mana_budget=mana,stone_budget=stones,max_towers=24,max_waves=5 if a.full else 1,duration_s=a.seconds))
    total=len(cases)
    if a.limit: cases=cases[:a.limit]
    manifest={'metadata':{'mode':'full' if a.full else 'quick','selected_cases':len(cases),'planned_cases':total,'bounded':True,'geometry':'classic seed 3; map index changes actual campaign HP/count multipliers only','wallet_policy':'Equal starting mana and stones within each map/wave group; no combat income reinvested. Unspent balances reported.','limits':['Real try_build buys common sharpshooter chassis with seeded stat rolls.','No blind-player policy or exploration/merchant cost claim.','Wave survival is right censored at selected waves and simulated seconds.','Classic map travel is suppressed only in this tool to continue the fixed-geometry wave band; not a campaign win.','Map2/3 use campaign scaling on the identical classic geometry, not generated map topology.']},'cases':cases}
    result=run_probe('res://tools/craft_value_ab.gd',manifest,a.out,'craft',timeout=a.timeout)
    pairs = []
    grouped = {}
    for row in result['rows']:
        grouped.setdefault((row['map_index'], row['start_wave']), {})[row['id']] = row
    for (map_index, wave), group in grouped.items():
        for first, second in [('A_plain_many','B_one_layer'),('B_one_layer','C_deep'),('A_plain_many','C_deep'),('A_plain_many','D_ice_spread'),('C_shallow','C_deep'),('C_shallow_plus_tower','C_deep'),('B_one_layer','B_plus_tower')]:
            if first not in group or second not in group: continue
            x,y=group[first],group[second]
            pair={'map_index':map_index,'wave':wave,'baseline':first,'candidate':second,'both_affordable':x['affordable'] and y['affordable']}
            pair['comparison_valid']=pair['both_affordable'] and all(not r.get('marginal_tower_requested',False) or r.get('marginal_tower_added',False) for r in (x,y))
            if not pair['comparison_valid']: pair['not_measured_reason']='Build or marginal extra tower unaffordable; not a zero-return observation'
            for metric in ['damage_real','kills','leaked','castle_hp','frozen_share','waves_cleared','spent_mana','spent_stones']:
                if metric in x and metric in y: pair[metric+'_delta']=y[metric]-x[metric]
            pair['return_limit']='Fixed wallet caps with reported unequal actual spending; delta is realized whole-build return, not an isolated causal graft effect.'
            pairs.append(pair)
    result['comparisons']=pairs
    (a.out/'craft.json').write_text(json.dumps(result, indent=2))
    write_csv(result['rows'],a.out/'craft.csv')
    write_csv(pairs,a.out/'craft-comparisons.csv')
    print(json.dumps({'rows':len(result['rows']),'out':str(a.out/'craft.json')}))

if __name__=='__main__': main()
