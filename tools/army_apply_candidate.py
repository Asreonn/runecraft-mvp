#!/usr/bin/env python3
"""Reproducible AP candidate from immutable pre-c1 spec; no runtime-generated values."""
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
s=json.loads((root/'tests/fixtures/army_feel_before.json').read_text())
s['coefficients'].update(depth_damage=.8,depth_economy=.72,economy_params=['siphon','mark_pct'],area_secondary_damage=1.)
for k,v in [('dot_tick',.45),('status_apply',.60),('field',.30)]:s['carriers'][k]['coef']=v
s['scale'].update(enemy_count=2.25,enemy_hp=.446666666666667,hit_damage=.25)
s['scale']['note']='AP: 1.5x more troops than AN9, HP /1.5 (total wave threat within 10%); first-wave HP x1.09 prevents 3-hit breakpoints from overshooting 35%. Attack x2 retained, hit .25. All projectile/beam primary hits share matching five-wave HP growth; native control/economy abilities and intervals remain distinct. Reference sim excludes runtime scale.'
s['waves'].update(hp_base=14.,hp_growth=1.22,initial_hp_mult=1.09)
s['waves']['note']='AP/AN9: kind totals use the pattern and scale.enemy_count; one camp owns five whole waves, contiguous kind ranks, no pack pauses. packs only supplies maximum release cadence.'
# Matching-grade direct damage: upgrades must keep up with five waves of 1.22 growth.
for rid,base in [('light',10.3),('stone',10.3),('fire',10.3),('electric',10.3),('ice',10.3),('water',10.3),('mana',10.3)]:
 for g in range(1,6):s['runes'][rid]['grades'][str(g)]['hit']=round(base*1.22**(5*(g-1)),3)
# Control unlocks and durations retain a separate budget from primary damage.
for g in range(2,6):
 d=s['runes']['fire']['grades'][str(g)]
 d.update(burn_dps=[1.5,4.,10.,25.][g-2],burn_dur=[4.,5.,5.,6.][g-2])
 if g>=3:d.update(trail_dps=[8.,18.,40.][g-3],trail_dur=[4.,4.5,5.][g-3],trail_r=[.6,.7,.8][g-3])
s['runes']['fire']['ops']['burn']['trail_r']='$trail_r'
for a in s['runes']['fire']['abilities']:
 if a['id']=='fire_trail':
  for op in a.get('graft_export',{}).values():
   if op['family']=='CreateGroundField':op['r']='$trail_r'
for g in range(2,6):
 d=s['runes']['ice']['grades'][str(g)]
 d.update(slow=[.35,.4,.45,.5][g-2],slow_dur=[2.5,3.,3.5,4.][g-2])
 if g>=3:d.update(cold_threshold=(2 if g==3 else 1),freeze=[2.,2.2,2.5][g-3])
for g in range(2,6):
 d=s['runes']['electric']['grades'][str(g)]
 d.update(chain=g,chain_power=[.7,.72,.75,.78][g-2])
 if g>=4:d.update(charge_max=3,discharge=[40.,100.][g-4],shock=[.4,.5][g-4])
for rid,damage_key,values in [('poison','dps',[1.4,2.5,5.5,13.,32.]),('blood','per_tile',[2.,4.,8.,18.,45.])]:
 for g in range(1,6):
  d=s['runes'][rid]['grades'][str(g)]
  d.update({damage_key:values[g-1],'dur':[4.,5.,5.,6.,7.][g-1]})
  d['max_stacks' if rid=='poison' else 'max_int']=([2,3,4,5,8] if rid=='poison' else [2,3,4,4,5])[g-1]
  if rid=='blood' and g>=4:d['rupture']=[45.,110.][g-4]
# Heavy area/summon families follow their own interval; no activation unlock is moved.
for rid,key,base in [('meteor','hit',15.),('volcano','lava',10.),('golem','punch',8.),('hive','bite',3.5)]:
 for g in range(1,6):s['runes'][rid]['grades'][str(g)][key]=round(base*1.22**(5*(g-1)),3)
for g in [4,5]:
 d=s['runes']['volcano']['grades'][str(g)];d.update(pool_dps=[15.,35.][g-4],pool_dur=4.)
# Per-second clocks stay at 1s: visible chips without doubling nested events/CPU.
s['coefficients']['note_v2']=s['coefficients']['note_v2'].replace('depth x0.72','damage depth x0.80 (economy x0.72)')
s['coefficients']['ap_note']='AP: damage depth .80; economy .72; control .85; width .75. One picked donor ability, identical compiler rules in Godot/Python. No global area penalty (1.0). See army_balance REPORT and measured artifacts. Ice cold threshold G3/G4/G5=2/1/1: native high-grade freeze must still trigger on a lethal hit, so selected freeze fields work on weaker earlier waves; G2 remains slow only.'
s['balance']['method']='AP data tuned against real waves and paired recipes; legacy fixed reference-DPS fit is historical. HP growth 1.22 per wave requires direct-damage grade growth 1.22^5; control/DoT budgets are separate.'
(root/'data/rune_mechanics_v1.json').write_text(json.dumps(s,ensure_ascii=False,indent=1)+'\n')
