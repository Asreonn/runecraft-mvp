#!/usr/bin/env python3
"""Campaign-wallet, exact twelve-graft, five-wave runtime measurements (Phase 1.5)."""
from __future__ import annotations
import argparse
import copy
import hashlib
import json
import math
from pathlib import Path
import sys
from balance_combat import run_probe, write_csv, project_output

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'rules/python'))
from resolver import Node, SPEC, parse, compile_recipe, graft_fee

FORMS = (('A',12,1,'branch'), ('B',6,2,'chain'), ('C',4,3,'chain'),
         ('C',4,3,'branch'), ('D',3,4,'chain'), ('D',3,4,'branch'))
BANDS = ((1,1,5),(1,6,10),(1,11,15),(1,16,20),(1,21,25),(2,21,25))


def rounded(x):
    """Godot roundi for nonnegative native prices (Python round is ties-to-even)."""
    return math.floor(x + .5)


def layout(layout_id, towers, layers, shape, recipe_set):
    if recipe_set == 'generic':
        root = ('fire',1,'fire_hit')
        donors = [('stone',1,'stone_hit'),('light',1,'light_beam'),('poison',1,'poison_tick'),('blood',1,'bleed')]
    else:
        # Intent B/F behaviours: propagate burn/ground field, freeze, push, poison.
        root = ('electric',2,'chain')
        donors = [('fire',3,'fire_trail'),('ice',3,'freeze'),('water',3,'push'),('poison',1,'poison_tick')]
    host = Node(root[0], root[1])
    cursor = host
    attach = root[2]
    for rid,grade,pick in donors[:layers]:
        child = Node(rid,grade,pick=pick)
        cursor.grafts.setdefault(attach,[]).append(child)
        if shape == 'chain':
            cursor, attach = child, pick
    nodes = [copy.deepcopy(host) for _ in range(towers)]
    return dict(layout=layout_id, towers=towers, layers=layers, shape=shape, recipe_set=recipe_set,
                recipes=[node.to_json() for node in nodes], graft_nodes=sum(n.size()-1 for n in nodes),
                max_depth=max(n.depth()-1 for n in nodes), max_width=max_width(host),
                behaviour='add tooltip damage/status' if recipe_set=='generic' else 'intent-derived propagation/field/freeze/push chain')


def max_width(node):
    return max([sum(len(k) for k in node.grafts.values())]+[max_width(c) for kids in node.grafts.values() for c in kids])


def quote(nodes, spec=SPEC):
    """Replicates actual recursive purchase order, price growth, combines and graft fees."""
    buys = {}
    sinks = dict(runes=0,combine=0,grafts=0)
    def visit(n):
        rid, grade = n['rune'], int(n['grade'])
        count = 2**(grade-1)
        k = buys.get(rid,0)
        shop = spec['economy']['shop']
        base = spec['economy']['rune_buy_g1_mana'][spec['runes'][rid]['buy']]
        for i in range(count):
            sinks['runes'] += rounded(base * min(shop['rune_price_growth']**(k+i),shop['rune_price_max_mult']))
        buys[rid] = k+count
        for g in range(1,grade):
            sinks['combine'] += spec['economy']['combine']['fee_mana_per_target_grade_minus_1'] * g * 2**(grade-g-1)
        size = 1
        for kids in n.get('grafts',{}).values():
            for child in kids:
                visit(child)
                size += Node.from_json(child).size()
                sinks['grafts'] += rounded(graft_fee(size,spec))
    for n in nodes: visit(n)
    return sum(sinks.values()), sinks


def checkpoint_budgets(profile_dir, seeds):
    rows=[]
    base_dir = Path(profile_dir).resolve()
    for profile in ('average','expert'):
        for seed in seeds:
            p=base_dir/f'{profile}-{seed}.json'
            result=json.loads(p.read_text())
            if not result.get('complete') or abs(result.get('dt',0)-1/60)>1e-10:
                raise ValueError(f'Completed 60Hz profile required: {p}')
            source_hash=hashlib.sha256(p.read_bytes()).hexdigest()
            for map_index,start,end in BANDS:
                wave=next((w for w in result['waves'] if w['map']==map_index and w['wave']==end),None)
                if wave is None:
                    rows.append(dict(profile=profile,seed=seed,map_index=map_index,start_wave=start,end_wave=end,
                                     available=False,source=str(p.relative_to(ROOT)),source_sha256=source_hash,
                                     unavailable_reason='profile did not reach checkpoint'))
                    continue
                rows.append(dict(profile=profile,seed=seed,map_index=map_index,start_wave=start,end_wave=end,
                                 available=True,mana_budget=wave['wallet_end']['mana'],stone_budget=wave['wallet_end']['stones'],
                                 wallet_start=wave['wallet_start'],wallet_end=wave['wallet_end'],source_wave=end,
                                 source=str(p.relative_to(ROOT)),source_sha256=source_hash))
    return rows


def manifest(budgets, mixes=('native',), rarities=('common','realistic'), models=('wallet','matched')):
    cases=[]
    for budget in budgets:
        for recipe_set in ('generic','synergy'):
            builds=[layout(*form,recipe_set) for form in FORMS]
            for b in builds:
                b['quote_mana'],b['quote_sinks']=quote(b['recipes'])
                shop=SPEC['economy']['shop']
                b['quote_stones']=sum(rounded(shop['tower_cost_base']*min(shop['tower_cost_growth']**i,shop['tower_price_max_mult'])) for i in range(b['towers']))
            for mix in mixes:
                for rarity in rarities:
                    for model in models:
                        # Quote-only target is shared; exact paid-pack spending is separately reported.
                        target_mana=max(b['quote_mana'] for b in builds)
                        target_stones=max(b['quote_stones'] for b in builds)
                        for b in builds:
                            c=dict(b,**budget,mix=mix,rarity_policy=rarity,budget_model=model,
                                   target_mana=min(target_mana,budget.get('mana_budget',0)),
                                   target_stones=min(target_stones,budget.get('stone_budget',0)),
                                   dt=1/60,wave_cap=5,wave_seconds=600)
                            c['id']='-'.join(map(str,(budget['profile'],budget['seed'],budget['map_index'],budget['start_wave'],recipe_set,b['layout'],b['shape'],rarity,model,mix)))
                            cases.append(c)
    return dict(metadata=dict(schema=2,complete=False,dt=1/60,budget_source='measured checkpoint wallet_end; retrospective reset-layout comparison, no assets or refunds',
                             equal_spend_policy='legal host-grade upgrades retain shape and twelve grafts; real paid packs fill stone gap where available; report residuals',
                             geometry='native generated 64x64 campaign map for run seed and map index; full common explored corridor supplied equally as a placement-control fixture',
                             income_policy='native combat income retained in final bank, never reinvested in this static camp test',
                             mixes=list(mixes),limits=['Checkpoint end wallet is retrospective and is not an accessible wallet at the preceding band start.',
                             'Exploration is fixed as a shared geometry/control fixture, not claimed paid by the reset-layout wallet.',
                             'Five-wave castle loss stops naturally; failed earlier waves do not represent completed five-wave combat.',
                             'Matched spend is discrete and dual-currency; residual is explicit, never called exactly equal.',
                             'Realistic rarity uses only current paid advertised castle/traveler stock; no free rarity or fabricated packs.']),cases=cases)


def validate_rows(rows):
    for row in rows:
        if not row.get('affordable'): continue
        assert row['graft_node_instances']==12, row['id']
        assert len(row['purchases'])==row['towers'],row['id']
        assert row['spent_mana'] <= row['mana_budget']+1e-6,row['id']
        assert row['spent_stones'] <= row['stone_budget'],row['id']
        assert row['fired_graft_node_instances'] <= 12,row['id']
        for r in ('mana','stones'):
            assert abs(row[f'spent_{r}']+row[f'unspent_{r}']-row[f'{"stone" if r=="stones" else r}_budget'])<1e-5,row['id']



def comparisons(rows):
    """Paired realized returns; no forced completion or synthetic leak avoidance."""
    pairs=[]
    keys=('profile','seed','map_index','start_wave','mix','rarity_policy','budget_model')
    for candidate in rows:
        if candidate['layout'] not in ('C','D'):continue
        for baseline_set in dict.fromkeys((candidate['recipe_set'],'generic')):
            baseline=next((r for r in rows if r['layout']=='A' and r['recipe_set']==baseline_set and all(r[k]==candidate[k] for k in keys)),None)
            if baseline is None:continue
            comparable=bool(baseline.get('affordable') and candidate.get('affordable') and baseline.get('complete_band') and candidate.get('complete_band'))
            pair=dict(candidate=candidate['id'],baseline=baseline['id'],both_affordable=bool(baseline.get('affordable') and candidate.get('affordable')),five_wave_comparison_valid=comparable)
            if comparable:
                avoided=baseline['leaked']-candidate['leaked']
                pair.update(leaks_avoided=avoided,leaks_avoided_per_100_mana=100*avoided/max(1,candidate['spent_mana']),leaks_avoided_per_stone=avoided/max(1,candidate['spent_stones']))
                for metric in ('damage_real','castle_hp','leaked','duration_s','controlled_share','spent_mana','spent_stones','unspent_mana','unspent_stones','damage_per_100_mana','damage_per_stone'):
                    pair[metric+'_delta']=candidate[metric]-baseline[metric]
            else:
                pair['invalid_reason']='Both complete layouts and both native five-wave horizons required; affordability/death truncation is not a zero-return observation'
            pairs.append(pair)
    return pairs

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--profiles',type=Path,required=True); p.add_argument('--out',type=Path,required=True)
    p.add_argument('--seeds',default='3,7,11'); p.add_argument('--mixes',default='native')
    p.add_argument('--timeout',type=int,default=1200); p.add_argument('--limit',type=int,default=0)
    p.add_argument('--manifest-only',action='store_true'); p.add_argument('--repeat-first',action='store_true')
    p.add_argument('--rarities',default='common,realistic');p.add_argument('--models',default='wallet,matched')
    p.add_argument('--slice-start',type=int,default=0)
    a=p.parse_args(); out=project_output(a.out)
    budgets=checkpoint_budgets(a.profiles,[int(x) for x in a.seeds.split(',')])
    plan=manifest(budgets,a.mixes.split(','),a.rarities.split(','),a.models.split(','))
    full_count=len(plan['cases']);plan['cases']=plan['cases'][a.slice_start:]
    if a.limit:plan['cases']=plan['cases'][:a.limit]
    plan['metadata'].update(planned_cases=full_count,selected_cases=len(plan['cases']))
    (out/'budgets.json').write_text(json.dumps(budgets,indent=2))
    (out/'craft15-manifest.json').write_text(json.dumps(plan,indent=2))
    if a.manifest_only:
        print(json.dumps(dict(cases=len(plan['cases']),out=str(out))));return
    result=run_probe('res://tools/craft_value_v2.gd',plan,out,'craft15',a.timeout)
    validate_rows(result['rows'])
    result['comparisons']=comparisons(result['rows'])
    if a.repeat_first:
        sample=next(c for c in plan['cases'] if any(r['id']==c['id'] and r.get('affordable') for r in result['rows']))
        repeat=run_probe('res://tools/craft_value_v2.gd',dict(metadata=plan['metadata'],cases=[sample]),out/'repeat','craft15',a.timeout)
        original=next(r for r in result['rows'] if r['id']==sample['id'])
        if original != repeat['rows'][0]: raise ValueError('Camp replay is not deterministic')
        result['metadata']['determinism_replay']=dict(id=sample['id'],equal=True)
    (out/'craft15.json').write_text(json.dumps(result,indent=2,ensure_ascii=False))
    write_csv(result['rows'],out/'craft15.csv')
    write_csv(result['comparisons'],out/'craft15-comparisons.csv')
    print(json.dumps(dict(rows=len(result['rows']),affordable=sum(bool(r.get('affordable')) for r in result['rows']),out=str(out))))

if __name__=='__main__':main()
