"""Family ratios, shared curve, DoT weights and cold reapply semantics."""
import copy
from pathlib import Path
import sys
import unittest
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'rules/python'))
import resolver as r
import sim

class Identity(unittest.TestCase):
 def test_heavy_crowd_control_ratios_all_grades(self):
  for g in range(1,6):
   stats={rid:r.grade_stats(data,g) for rid,data in r.SPEC['runes'].items()}
   for heavy in ['stone','light']:
    for crowd,key in [('electric','hit'),('water','hit'),('meteor','hit'),('volcano','lava')]:
     self.assertGreaterEqual(stats[heavy]['hit']/stats[crowd][key],1.6-1e-4)
   for rid in ['fire','electric','water','stone','light']:
    self.assertLess(stats['ice']['hit'],stats[rid]['hit'])
 def test_shared_curve_all_damage_shapes(self):
  for rid,key in [('fire','hit'),('ice','hit'),('stone','hit'),('light','hit'),('electric','hit'),('water','hit'),('meteor','hit'),('volcano','lava'),('poison','dps'),('blood','per_tile')]:
   first=r.grade_stats(r.SPEC['runes'][rid],1)[key]
   for g in range(2,6):self.assertAlmostEqual(r.grade_stats(r.SPEC['runes'][rid],g)[key]/first,1.22**(5*(g-1)),delta=.004)
 def test_dot_native_potential_not_burst(self):
  for g in range(2,6):
   s=r.grade_stats(r.SPEC['runes']['fire'],g)
   # Lifetime ticks at >=50% even before the trail. Actual moving-death share
   # is a separate real-runtime measurement; G1 burn is still locked.
   self.assertGreaterEqual(s['burn_dps']*s['burn_dur'],s['hit'])
  for rid in ['poison','blood']:
   for g in range(1,6):self.assertFalse(any(o.family=='Damage' for o in r.compile_recipe(f'{rid}{g}').ops))
 def test_reapply_immunity_does_not_refresh_frozen_window(self):
  w=sim.World(['ice5'],count=1,hp=1e8,seconds=1)
  op=next(o for o in r.compile_recipe('ice5').ops if o.family=='ApplyStatus' and o.params['status']=='cold')
  e=w.enemies[0]; c=sim.Ctx(gen=0,budget={"left":16},tower=0)
  w.freeze(e,op,2.5,c); end=e.frozen_until
  w.t+=.2; w.freeze(e,op,2.5,c);self.assertEqual(e.frozen_until,end)
  w.t=end+float(r.SPEC['statuses']['cold']['reapply_immunity_s'])+.01
  w.freeze(e,op,2.5,c);self.assertGreater(e.frozen_until,end)

if __name__=='__main__':unittest.main()
