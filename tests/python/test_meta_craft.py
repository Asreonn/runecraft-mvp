"""F7 Specialization — crafting nodes UC03, UC05, UC07, UC09 (Python twin of tests/test_meta_craft.gd; UC01 is the craft
page counter, Godot only)."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import sim

FX = {
    'graft.first_bond': {'power': 1.15},
    'graft.delayed_warning': {'delay_s': 0.25, 'power': 1.15},
    'graft.second_place': {'window_s': 1.0},
    'graft.repeat_filter': {'window_s': 0.2, 'cap': 2.0},
}


def world(recipe, fx=(), n=6, gap=0.5):
    w = sim.World([recipe], hp=1e9, count=n)
    for i, e in enumerate(w.enemies):
        e.x, e.base_speed = i * gap, 0.0
    w.spec_fx = {k: dict(FX[k]) for k in fx}
    return w


def hit(w, e):
    t = w.towers[0]
    w.run_event(t.hit_ops, e, e.x, t.root_ctx())


def has(e, status):
    return any((k if isinstance(k, str) else "|".join(str(x) for x in k)).startswith(status + '|') for k in e.st)


class Craft(unittest.TestCase):
    def test_first_bond_uc03(self):
        w = world('electric4{chain:[fire2:burn]}')
        hit(w, w.enemies[0])
        burned0 = sum(1 for e in w.enemies if has(e, 'burn'))
        w = world('electric4{chain:[fire2:burn]}', ['graft.first_bond'])
        hit(w, w.enemies[0])
        burned1 = sum(1 for e in w.enemies if has(e, 'burn'))
        self.assertGreater(burned0, 1)
        self.assertEqual(burned1, 1)                        # once per delivery
        self.assertEqual(w.stats.get('graft.first_bond'), 1)
        self.assertEqual(w.stats.get('graft.first_bond.blocked'), burned0 - 1)

    def test_repeat_filter_uc09(self):
        w = world('fire3{fire_hit:[poison2:poison_tick]}', ['graft.repeat_filter'])
        e = w.enemies[0]
        hit(w, e)
        hit(w, e)                                          # same moment: merged
        self.assertEqual(w.stats.get('graft.repeat_filter.merged'), 1)
        w.t += 0.5
        hit(w, e)                                          # the next trigger carries the merged power
        self.assertEqual(w.stats.get('graft.repeat_filter.boosted'), 1)

    def test_second_place_uc07(self):
        w = world('fire3{fire_hit:[poison2:poison_tick]}', ['graft.second_place'])
        a, b = w.enemies[0], w.enemies[1]
        hit(w, a)
        self.assertFalse(has(b, 'poison'))
        hit(w, a)                                          # within 1 s: the graft goes to the nearest other enemy
        self.assertTrue(has(b, 'poison'))
        self.assertEqual(w.stats.get('graft.second_place'), 1)

    def test_second_place_uses_the_localized_radius(self):
        w = world('fire3{fire_hit:[poison2:poison_tick]}', ['graft.second_place'])
        w.spec_fx['graft.second_place']['range_tiles'] = 0.25
        a, b = w.enemies[0], w.enemies[1]
        hit(w, a)
        hit(w, a)
        self.assertFalse(has(b, 'poison'))
        self.assertEqual(w.stats.get('graft.second_place', 0), 0)

    def test_delayed_warning_uc05(self):
        w0 = world('fire3{fire_hit:[meteor3:meteor_strike]}')
        hit(w0, w0.enemies[0])
        w1 = world('fire3{fire_hit:[meteor3:meteor_strike]}', ['graft.delayed_warning'])
        hit(w1, w1.enemies[0])
        t0 = max(x[0] for x in w0.timers)
        t1 = max(x[0] for x in w1.timers)
        self.assertAlmostEqual(t1 - t0, 0.25, places=6)
        self.assertEqual(w1.stats.get('graft.delayed_warning'), 1)


if __name__ == '__main__':
    unittest.main(verbosity=1)
