#!/usr/bin/env python3
"""Round 2 candidate, reproducible from frozen round 1; never a campaign ramp."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
s = json.loads((ROOT/'tests/fixtures/army_round1.json').read_text())
s['graft_pick_mode'] = 'picked'
# Old G1 ratios anchor this shape: stone14/electric9/water6/ice6;
# single-heavy light is raised to the explicit >=1.6 crowd identity bar.
for rid, base in {'stone':18.,'light':16.,'electric':8.,'water':7.,'meteor':10.,'volcano':9.,'fire':3.,'ice':2.,'mana':4.5}.items():
 key = 'lava' if rid=='volcano' else 'hit'
 for g in range(1,6): s['runes'][rid]['grades'][str(g)][key] = round(base*1.22**(5*(g-1)),3)
for g in range(1,6):
 curve=1.22**(5*(g-1))
 fire=s['runes']['fire']['grades'][str(g)]
 if g>=2: fire['burn_dps']=round(.8*curve,3)
 if g>=3: fire['trail_dps']=round(1.2*curve,3)
 s['runes']['poison']['grades'][str(g)]['dps']=round(.7*curve,3)
 s['runes']['blood']['grades'][str(g)]['per_tile']=round(1.2*curve,3)
 if g>=4: s['runes']['volcano']['grades'][str(g)]['pool_dps']=round(1.5*curve,3)
 if g>=3:
  ice=s['runes']['ice']['grades'][str(g)]
  ice.update(cold_threshold=1 if g==5 else 2,freeze={3:1.2,4:1.6,5:2.5}[g])
s['statuses']['cold']['reapply_immunity_s']=.65
s['graft_everywhere']['off_carrier']['family_icd_s']={'CreateGroundField':.25}
s['scale']['note']='AP round 2 candidate: retain crowd count 2.25 and HP .4466667, attack x2 and hit .25; shared 1.22^5 grade curve with family-shaped hits and DoTs. Python omits runtime scale. No campaign ramp.'
s['coefficients']['ap_note']='AP round 2: damage depth .80, economy .72, control .85, width .75 retained for A/B. Field off-carrier ICD .25s, other families2s. Cold reapply immunity .65s after freeze end. Default picked pending user choice.'
s['balance']['method']='AP round 2 candidate: shared grade growth 1.22^5, family hit shape, separately measured ticks/fields/control. Values provisional pending intent checks; no campaign ramp.'
(ROOT/'data/rune_mechanics_v1.json').write_text(json.dumps(s,ensure_ascii=False,indent=1)+'\n')
