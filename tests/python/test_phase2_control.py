"""Enemy control traits act identically on durations, slows and force moves."""
import sys
import unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import sim
import resolver

class ControlTraits(unittest.TestCase):
    def world(self, resistance):
        w = sim.World(['fire1'], hp=1_000_000, count=1)
        e = w.enemies[0]
        e.control_resist = resistance
        e.x = 6
        return w, e, sim.Ctx(0, {'used': 0}, tower=0)

    def test_clamped_trait(self):
        for r, expected in [(-1, 1), (0, 1), (.5, .5), (1, 0), (2, 0)]:
            self.assertEqual(sim.Enemy(0,0,1,1,control_resist=r).control_factor(), expected)

    def test_freeze_scales_duration_without_changing_source(self):
        op = next(o for o in resolver._walk(resolver.compile_recipe('ice3').ops) if o.params.get('status') == 'cold')
        for r in [0,.5,1]:
            w,e,c = self.world(r)
            w.freeze(e,op,2,c)
            if r >= 1:
                self.assertLessEqual(e.frozen_until, w.t)
                self.assertIsNone(e.frozen_by)
                self.assertEqual(w.stats.get('frozen', 0), 0)
            else:
                self.assertAlmostEqual(e.frozen_until-w.t,2*(1-r))
                self.assertIs(e.frozen_by,op)

    def test_slow_scales_movement_not_status_expiry(self):
        for r in [0,.5,1]:
            w,e,c = self.world(r)
            e.st[('slow','test')]={'op':None,'pct':.6,'left':10}
            w.towers.clear()
            w.step()
            self.assertAlmostEqual(e.x-6,sim.REF['wave']['speed_tiles_s']*w.dt*(1-.6*(1-r)))
            self.assertAlmostEqual(e.st[('slow','test')]['left'],10-w.dt)

    def test_push_scales_distance(self):
        op = next(o for o in resolver._walk(resolver.compile_recipe('water3').ops) if o.family == 'ForceMove')
        for r in [0,.5,1]:
            w,e,c = self.world(r)
            w.push(e,op,c)
            self.assertAlmostEqual(6-e.x,op.params['dist']*(1-r))

if __name__ == '__main__': unittest.main(verbosity=2)
