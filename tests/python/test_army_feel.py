"""AP runtime-data contracts + actual reference AF2 payload; compiler parity remains separate."""
import sys
import unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'rules/python'))
import resolver as r
import sim
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from army_ap6_probe import ObservedWorld

class ArmyFeel(unittest.TestCase):
 def test_wave_threat_and_hits(self):
  s=r.SPEC
  for wave in (1,5,10,15,20,25):
   grade=min(5,1+(wave-1)//5)
   hp=s['waves']['hp_base']*s['waves']['hp_growth']**(wave-1)*s['scale']['enemy_hp']*(s['waves']['initial_hp_mult'] if wave==1 else 1.)
   # vNext: the heavy single hit is Stone; feel band is 4-55 % of a normal enemy HP
   hit=r.grade_stats(s['runes']['stone'],grade)['hit']*s['scale']['hit_damage']*.9
   self.assertGreaterEqual(hit/hp,.04)
   self.assertLessEqual(hit/hp,.55)
  self.assertAlmostEqual(s['scale']['enemy_count']*s['scale']['enemy_hp']*(s['waves']['initial_hp_mult'] if wave==1 else 1.),1.5*.67)
 def test_unlocks_and_monotone_chain(self):
  for g in range(1,6):
   ops=r.compile_recipe(f'ice{g}').ops
   cold=[o for o in ops if o.family=='ApplyStatus' and o.params['status']=='cold']
   self.assertEqual(bool(cold),g>=3)
   if cold:
    self.assertEqual(cold[0].params['threshold'],1 if g==5 else 2)
    self.assertGreaterEqual(cold[0].params['freeze'],1.2)
   chains=[o for o in r.compile_recipe(f'electric{g}').ops if o.family=='ChainTransfer']
   self.assertEqual([o.params['hops'] for o in chains],[] if g==1 else [g])
 def test_af2_reference_has_real_gain(self):
  # The unscaled reference has no lane queue and much stronger native hits.
  # Check its actual field/control gain here; the paired Godot probe owns the
  # runtime +15% damage / +5 percentage-point acceptance bar.
  host=ObservedWorld(['ice4'],hp=1e6,count=12,seconds=24)
  alone=host.run()
  recipe='ice4{freeze:[fire3:fire_trail{fire_trail:[ice2:chill]}]}'
  graft=ObservedWorld([recipe],hp=1e6,count=12,seconds=24)
  combo=graft.run()
  self.assertGreater(combo['damage'],alone['damage'])
  self.assertGreater(graft.prevented_walk_seconds/graft.alive_seconds,
                     1.15*host.prevented_walk_seconds/host.alive_seconds)
  self.assertGreater(combo['frozen'],0)
  self.assertGreater(combo['fields'].get('fire_field',0),0)
 def test_tick_and_stack_budget(self):
  self.assertEqual(r.SPEC['reference']['tick_s'],1.)
  self.assertEqual(r.SPEC['reference']['field_tick_s'],1.)
  for rid,key in [('poison','max_stacks'),('blood','max_int')]:
   caps=[r.grade_stats(r.SPEC['runes'][rid],g)[key] for g in range(1,6)]
   self.assertEqual(caps,sorted(caps))
  self.assertEqual(r.grade_stats(r.SPEC['runes']['poison'],5)['max_stacks'],8)

if __name__=='__main__': unittest.main()
