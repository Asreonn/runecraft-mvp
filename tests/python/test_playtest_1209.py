"""Regression tests for Playtest 9 Dec (G1 Poison Trail recursion, G2 continuous strips, G3 growing field cap)."""
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "rules" / "python"))

import sim
from resolver import compile_recipe, _f


class TestPlaytest1209(unittest.TestCase):
    def test_nt09_authored_numeric_text_precision(self):
        self.assertEqual(_f(0.45), "0,45")
        self.assertEqual(_f(1.25), "1,25")
        self.assertEqual(_f(2.0), "2")
        self.assertEqual(_f(-0.00000001), "0")

    def test_g1_poison_trail_no_recursion_and_bounded_strip(self):
        w = sim.World([], seconds=12.0, artifacts=["V3_POISON_TRAIL"])
        w.dt = 0.05
        e0 = sim.Enemy(id=1, x=1.0, hp=1e6, max_hp=1e6, base_speed=1.0)
        e1 = sim.Enemy(id=2, x=0.4, hp=1e6, max_hp=1e6, base_speed=1.0)
        e0._world = w
        e1._world = w
        w.enemies = [e0, e1]
        c = compile_recipe("poison3")
        w.run_event(c.ops, e0, e0.x, w.ctx_new(0, 0))
        for _ in range(200):  # 10 s
            w.step()
        for e in (e0, e1):
            for k in e.st:
                ks = k if isinstance(k, str) else "|".join(str(x) for x in k)
                self.assertNotIn(".v3_trail.v3_trail", ks)
                self.assertEqual(ks.count("v3_trail"), 0)
        # Only e0 drops a strip; e1's trail-applied poison must never drop a new strip.
        poison_strips = [f for f in w.fields if f.kind == "poison_trail"]
        self.assertLessEqual(len(poison_strips), 1)
        e1_strips = [f for f in poison_strips if f"|{e1.id}|" in f.strip_key]
        self.assertEqual(len(e1_strips), 0)
        self.assertTrue(e1.hp < 1e6, "follower enemy should take poison damage from strip")

    def test_g2_continuous_fire_trail_and_trailing_strips(self):
        w = sim.World([], seconds=5.0)
        w.dt = 0.05
        e0 = sim.Enemy(id=1, x=1.0, hp=1e6, max_hp=1e6, base_speed=1.4)
        e1 = sim.Enemy(id=2, x=0.3, hp=1e6, max_hp=1e6, base_speed=1.4)
        e0._world = w
        e1._world = w
        w.enemies = [e0, e1]
        c = compile_recipe("fire3")
        w.run_event(c.ops, e0, e0.x, w.ctx_new(0, 0))
        for _ in range(30):  # 1.5 s
            w.step()
        fire_strips = [f for f in w.fields if f.kind == "fire_trail" and f.strip]
        self.assertEqual(len(fire_strips), 1)
        self.assertGreaterEqual(len(fire_strips[0].points), 4)
        self.assertLess(e1.hp, 1e6)

    def test_g3_growing_field_uses_cap_param(self):
        w = sim.World([], seconds=6.0, artifacts=["V3_GROWING_FIELD"])
        w.dt = 0.05
        dmg_op = sim._dmg_op(20.0, "fire", "grow")
        f = sim.Field(5.0, 0.8, 8.0, [dmg_op], [], 0, "fire_field", 0, dur=8.0, next_tick=4.2, tick_interval=1.0)
        w.add_field(f, "test")
        e = sim.Enemy(id=1, x=6.15, hp=1000.0, max_hp=1000.0, base_speed=0.0)
        e._world = w
        w.enemies = [e]
        for _ in range(80):  # 4.0 s
            w.step()
        self.assertAlmostEqual(f.r, 0.8 * 1.6, places=3)
        for _ in range(6):  # tick at 4.2 s
            w.step()
        self.assertLess(e.hp, 1000.0)


if __name__ == "__main__":
    unittest.main()
