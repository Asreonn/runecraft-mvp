"""Enemy control traits act identically on durations, slows and force moves."""
import sys
import unittest
from unittest.mock import patch
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import sim
import legacy_water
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
        op = next(o for o in resolver._walk(legacy_water.compile_recipe('water3').ops) if o.family == 'ForceMove')
        for r in [0,.5,1]:
            w,e,c = self.world(r)
            w.push(e,op,c)
            self.assertAlmostEqual(6-e.x,op.params['dist']*(1-r))

    def test_push_resistance_uses_existing_stacks_and_decays(self):
        op = next(o for o in resolver._walk(legacy_water.compile_recipe('water3').ops) if o.family == 'ForceMove')
        w, e, c = self.world(0)
        dist = op.params['dist']
        w.push(e, op, c)
        w.push(e, op, c)
        self.assertAlmostEqual(6 - e.x, dist * 1.6)
        self.assertEqual(e.push_stacks, 2)
        w.t = 1.5
        w.decay_push_resistance(e)
        self.assertEqual(e.push_stacks, 1)
        w.t = 3.0
        w.decay_push_resistance(e)
        self.assertEqual(e.push_stacks, 0)

    def test_conductive_water_fire_cannot_hold_enemy_over_four_seconds(self):
        recipe = 'electric5{conductive:[water5:push,fire5:burn]}'

        def run(multiplier):
            with patch.dict(sim.SPEC['push_resistance'], distance_multiplier=multiplier):
                world = sim.World(['electric5'] * 6, hp=1_000_000, count=1, tower_xs=[7] * 6, seconds=12)
                for tower in world.towers:
                    tower.hit_ops = legacy_water.compile_recipe(recipe).ops
                enemy = world.enemies[0]
                enemy.x = start = 5.0
                recovered = None
                for step in range(round(world.seconds / world.dt)):
                    world.step()
                    if (step + 1) % round(1.0 / world.dt) == 0 and enemy.x > start + 0.05 and recovered is None:
                        recovered = round(world.t, 2)
                self.assertGreater(world.stats['push.without_bleed'], 0)
                return recovered, enemy.x

        old_recovered, old_end = run(1.0)
        self.assertIsNone(old_recovered)
        self.assertLess(old_end, 5.0)
        recovered, end = run(0.6)
        self.assertLessEqual(recovered, 4.0)
        self.assertGreater(end, 10.0)


if __name__ == '__main__': unittest.main(verbosity=2)
