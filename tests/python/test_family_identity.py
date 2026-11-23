"""Family ratios, shared curve, DoT weights and cold reapply semantics."""
import copy
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import resolver as r
import sim

PROJECTILES = ['fire', 'ice', 'electric', 'water', 'stone', 'light', 'mana']


class Identity(unittest.TestCase):
    def test_shared_grade_budget_and_heavy_stone_hit(self):
        # Under Rune Kit vNext, the grade budget is shared, so per-second value
        # of a G1 attack is close for every projectile rune (spec §4.1).
        b1 = float(r.SPEC['vnext']['grade_budget'][0]) / 1.5
        for rid in PROJECTILES:
            rune = r.SPEC['runes'][rid]
            per_s = float(r.grade_stats(rune, 1)['hit']) / float(rune.get('attack_s', r.SPEC['reference']['attack_period_s']))
            self.assertGreaterEqual(per_s, b1 * 0.65, f'{rid} below shared budget')
            self.assertLessEqual(per_s, b1 * 1.35, f'{rid} above shared budget')

        # Stone is the heaviest single hit at all grades.
        for grade in range(1, 6):
            stone = float(r.grade_stats(r.SPEC['runes']['stone'], grade)['hit'])
            for rid in PROJECTILES:
                if rid != 'stone':
                    val = float(r.grade_stats(r.SPEC['runes'][rid], grade)['hit'])
                    self.assertGreaterEqual(stone, val, f'stone < {rid} at G{grade}')

    def test_dot_native_potential_not_burst(self):
        for grade in range(2, 6):
            fire = r.grade_stats(r.SPEC['runes']['fire'], grade)
            self.assertGreaterEqual(float(fire['burn_dps']) * float(fire['burn_dur']), float(fire['hit']))
        for rid in ['poison', 'blood']:
            for grade in range(1, 6):
                self.assertFalse(any(o.family == 'Damage' for o in r.compile_recipe(f'{rid}{grade}').ops))

    def test_reapply_immunity_does_not_refresh_frozen_window(self):
        w = sim.World(['ice5'], count=1, hp=1e8, seconds=1)
        op = next(o for o in r.compile_recipe('ice5').ops if o.family == 'ApplyStatus' and o.params['status'] == 'cold')
        e = w.enemies[0]
        c = sim.Ctx(gen=0, budget={'left': 16}, tower=0)
        w.freeze(e, op, 2.5, c)
        end = e.frozen_until
        w.t += 0.2
        w.freeze(e, op, 2.5, c)
        self.assertEqual(e.frozen_until, end)
        self.assertEqual(w.stats.get('freeze_immune', 0), 1)
        w.t = end + float(r.SPEC['statuses']['cold']['reapply_immunity_s']) + 0.01
        w.freeze(e, op, 2.5, c)
        self.assertGreater(e.frozen_until, end)


if __name__ == '__main__':
    unittest.main()
