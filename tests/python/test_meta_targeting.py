"""F7 targeting policies — Python twin of scripts/targeting.gd (tests/test_meta_targeting.gd checks the Godot side).
first = furthest along the road, last = least far, strongest = most HP, weakest = least HP; ties by lower enemy id;
a tower keeps its target while it stays in range."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import sim


def world(policy):
    w = sim.World(['fire1'], hp=1e6, count=3)
    t = w.towers[0]
    t.policy = policy
    # same layout as the Godot test: rear (x lowest, 500 HP), middle (90 HP), front (x highest, 300 HP)
    for e, x, hp in zip(w.enemies, (t.x - 0.5, t.x, t.x + 0.5), (500.0, 90.0, 300.0)):
        e.x, e.hp = x, hp
    return w, t


class Targeting(unittest.TestCase):
    def test_choose(self):
        w, t = world('first')
        es = t.in_range()
        self.assertEqual(len(es), 3)
        rear, mid, front = w.enemies
        self.assertIs(sim.choose_target(es, 'first'), front)
        self.assertIs(sim.choose_target(es, 'last'), rear)
        self.assertIs(sim.choose_target(es, 'strongest'), rear)
        self.assertIs(sim.choose_target(es, 'weakest'), mid)
        self.assertIsNone(sim.choose_target([], 'last'))

    def test_ties_break_by_id(self):
        w, t = world('weakest')
        for e in w.enemies:
            e.hp = 100.0
        self.assertIs(sim.choose_target(t.in_range(), 'weakest'), min(w.enemies, key=lambda e: e.id))

    def test_pick_is_sticky(self):
        w, t = world('weakest')
        rear, mid, front = w.enemies
        self.assertIs(t.pick(), mid)
        mid.hp = 1000.0
        self.assertIs(t.pick(), mid)          # still in range: kept
        t.target = None
        self.assertIs(t.pick(), front)        # a new choice follows the policy again (front now weakest)

    def test_last_policy_hits_the_rear_enemy_in_combat(self):
        w, t = world('last')
        rear, mid, front = w.enemies
        for e in w.enemies:
            e.base_speed = 0.0
        hp0 = {e.id: e.hp for e in w.enemies}
        for _ in range(60):
            w.step()
        self.assertLess(rear.hp, hp0[rear.id])
        self.assertEqual(front.hp, hp0[front.id])

    def test_first_threat_ut13(self):
        w, t = world('first')
        rear, mid, front = w.enemies
        w.spec_fx = {"tower.first_threat": {"focus_s": 2.0}}
        self.assertIs(t.pick(), front)
        t.target = None
        rear.kind = "mage"
        self.assertIs(t.pick(), rear)                       # first elite of the wave is focused
        self.assertEqual(w.stats.get("target.first_threat"), 1)
        w.t += 2.1
        t.target = None
        self.assertIs(t.pick(), front)                      # focus over
        mid.kind = "shielded"
        t.target = None
        self.assertIs(t.pick(), front)                      # once per wave
        self.assertEqual(w.stats.get("target.first_threat"), 1)

    def test_site_plan_ut01(self):
        w, t = world('first')
        rear, mid, front = w.enemies
        rear.kind = "boss"
        self.assertIs(t.pick(), front)                      # no node: road order
        w.spec_fx = {"tower.site_plan": {}}
        self.assertIs(t.pick(), rear)                       # the first tower takes the boss


if __name__ == '__main__':
    unittest.main(verbosity=1)
