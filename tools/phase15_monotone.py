#!/usr/bin/env python3
"""Reproduce advanced picked_plus_hit drops and isolate mechanisms without changing rules.

Ablations are diagnostics inside this process, never balance proposals or source writes.
The reference's continuous targeting and absent runtime scale remain explicit.
"""
from __future__ import annotations
import argparse
from collections import Counter
from copy import deepcopy
import json
from pathlib import Path
import sys
ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT/'rules/python'),str(ROOT/'tests/python')]
import resolver
import sim
import test_monotone_v2 as matrix

class ObservedWorld(sim.World):
    def __init__(self, recipe, ablation='none'):
        self.ablation = ablation
        self.observed = Counter()
        self.target_trace = []
        self.native_burn_targets = set()
        super().__init__([recipe],hp=1e7,count=8,seconds=14.0)

    def apply_status(self,e,o,ctx,stacks=1):
        status=o.params['status']
        if o.depth == 0 and status == 'burn':self.native_burn_targets.add(e.id)
        if self.ablation=='no_added_wet' and o.depth>0 and status=='wet':return
        if self.ablation=='no_added_control' and o.depth>0 and status in ('slow','cold','stun'):return
        super().apply_status(e,o,ctx,stacks)

    def push(self,e,o,ctx):
        if self.ablation=='no_added_push' and o.depth>0:return
        super().push(e,o,ctx)

    def deal(self,e,amount,element,ctx,cause='',armor_bypass=0.0):
        before=self.stats['damage']
        super().deal(e,amount,element,ctx,cause,armor_bypass)
        self.observed['damage_depth_'+str(ctx.gen)]+=self.stats['damage']-before

    def step(self):
        super().step()
        self.observed['enemy_seconds']+=len(self.alive())*self.dt
        self.observed['frozen_seconds']+=sum(self.t<e.frozen_until for e in self.alive())*self.dt
        self.observed['wet_seconds']+=sum(e.has('wet') for e in self.alive())*self.dt
        self.observed['in_range_seconds']+=len(self.towers[0].in_range())*self.dt
        if round(self.t/self.dt)%20==0:
            self.target_trace.append({'t':round(self.t,2),'x':[round(e.x,3) for e in self.enemies],
              'target':self.towers[0].target.id if self.towers[0].target else None})


def trial(recipe,ablation='none'):
    old_budget=sim.BUD['applications_per_root_event']
    if ablation=='large_event_budget': sim.BUD['applications_per_root_event']=10000
    try:
        world=ObservedWorld(recipe,ablation)
        world.run()
        return {'stats':deepcopy(world.stats),'diag':deepcopy(world.diag),
                'observed':dict(world.observed),'native_burn_targets':sorted(world.native_burn_targets),'trace':world.target_trace}
    finally:sim.BUD['applications_per_root_event']=old_budget


def added(base,ability,rid):
    donor=resolver.parse(rid+'5')
    donor.pick=resolver.SPEC['runes'][rid]['abilities'][-1]['id']
    return matrix.add_donor(base,ability,resolver.canonical(donor)),resolver.canonical(donor)


def measure():
    original=resolver.SPEC.get('graft_pick_mode')
    resolver.SPEC['graft_pick_mode']='picked_plus_hit'
    checked=0;drops=[];worst=0
    try:
        for base in matrix.BASES:
            d0,m0=matrix.total(base)
            root=resolver.parse(base)
            for ability in resolver.SPEC['runes'][root.rune]['abilities']:
                if ability['grade']>root.grade:continue
                for rid in resolver.SPEC['runes']:
                    if not resolver.check_graft(base,ability['id'],rid+'1')[0]:continue
                    recipe,donor=added(base,ability['id'],rid)
                    d1,m1=matrix.total(recipe);checked+=1
                    drop=(d0-d1)/d0 if d0 else 0
                    mdrop=(m0-m1)/m0 if m0 else 0
                    worst=max(worst,drop,mdrop)
                    if max(drop,mdrop)<=matrix.TOL:continue
                    before=trial(base);after=trial(recipe)
                    assert abs(before['stats']['damage']-d0)<1e-6
                    assert abs(after['stats']['damage']-d1)<1e-6
                    interventions={k:trial(recipe,k) for k in ('large_event_budget','no_added_wet','no_added_control','no_added_push')}
                    drops.append({'base':base,'ability':ability['id'],'donor':donor,'recipe':recipe,
                      'damage_drop':drop,'mana_drop':mdrop,'before':before,'after':after,
                      'diagnostic_ablations':interventions})
        return {'complete':True,'mode':'picked_plus_hit','checked':checked,'drops':drops,'worst_drop':worst,
                'model_limit':'Python continuous 1D/no-kill 14s, no runtime scale/passives/lane traffic; diagnostic ablations do not modify source rules',
                'source_sha256':{str(p.relative_to(ROOT)):__import__('hashlib').sha256(p.read_bytes()).hexdigest() for p in (ROOT/'rules/python/sim.py',ROOT/'rules/python/resolver.py',ROOT/'data/rune_mechanics_v1.json')}}
    finally:
        if original is None:resolver.SPEC.pop('graft_pick_mode',None)
        else:resolver.SPEC['graft_pick_mode']=original


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--out',type=Path,required=True);a=p.parse_args()
    out=a.out.resolve()
    if not out.is_relative_to(ROOT):p.error('Output must stay inside project')
    result=measure();out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(result,ensure_ascii=False,indent=2))
    print(f"{result['checked']} additions; {len(result['drops'])} drops; worst {result['worst_drop']:.2%}")
    for r in result['drops']:
        print(r['recipe'],f"drop {r['damage_drop']:.2%}", {k:round(v['stats']['damage'],2) for k,v in r['diagnostic_ablations'].items()},flush=True)

if __name__=='__main__':main()
