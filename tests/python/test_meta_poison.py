"""F7 Specialization — poison nodes UP01, UP05–UP07, UP09, UP10 (Python twin of tests/test_meta_poison.gd).
UP03 (inspector) and UP08 (ledger rows) are display only and tested in Godot."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import sim

FX = {
    'target.poison_modes': {},
    'poison.threshold_mark': {'before': 1},
    'poison.contagious_end': {'frac': 0.5, 'range_tiles': 1.5},
    'poison.intensify': {'max_add': 2},
    'poison.clock': {'cd_s': 0.5, 'power': 1.20},
    'poison.plague': {'targets': 2, 'tick_mult': 0.80},
}


def world(recipe='poison3', fx=(), n=4, gap=0.4):
    w = sim.World([recipe], hp=1e6, count=n)
    for i, e in enumerate(w.enemies):
        e.x, e.base_speed = i * gap, 0.0
    w.spec_fx = {k: dict(FX[k]) for k in fx}
    return w


def hit(w, e, times=1):
    t = w.towers[0]
    for _ in range(times):
        w.run_event(t.hit_ops, e, e.x, t.root_ctx())


def poison(e):
    for k, v in e.st.items():
        ks = k if isinstance(k, str) else "|".join(str(x) for x in k)
        if ks.startswith('poison|'):
            return ks, v
    return None, None


class Poison(unittest.TestCase):
    def test_intensify_up07(self):
        w0 = world()
        hit(w0, w0.enemies[0], 8)
        self.assertEqual(poison(w0.enemies[0])[1]['int'], 1)
        w = world(fx=['poison.intensify'])
        hit(w, w.enemies[0], 8)
        v = poison(w.enemies[0])[1]
        self.assertEqual(v['int'], 3)                     # +2 at most
        self.assertEqual(w.stats.get('poison.intensify'), 2)
        self.assertGreater(w.stats.get('dot.capped', 0), 0)

    def test_threshold_mark_up05(self):
        w = world(fx=['poison.threshold_mark'])
        e = w.enemies[0]
        cap = sim.World.dot_max_stacks(w, poison(e)[1]['op'].params) if poison(e)[1] else None
        hit(w, e)
        cap = w.dot_max_stacks(poison(e)[1]['op'].params)
        hit(w, e, cap - 2)                                # now at cap − 1
        self.assertEqual(poison(e)[1]['stacks'], cap - 1)
        self.assertEqual(w.stats.get('poison.threshold_mark'), 1)
        self.assertTrue(e.poison_marked)

    def test_near_threshold_and_fresh_up01(self):
        w = world()
        a, b, c, d = w.enemies
        hit(w, a, 1)
        hit(w, b, 3)
        es = sorted(w.enemies, key=lambda e: (-e.x, e.id))     # in_range() order
        self.assertIs(sim.choose_target(es, 'near_threshold'), b)
        self.assertIs(sim.choose_target(es, 'fresh'), next(e for e in es if e not in (a, b)))

    def test_clock_up09(self):
        def drops(fx, recipe='poison3{poison_tick:[fire2:fire_hit]}'):
            w = world(recipe, fx=fx)
            e = w.enemies[0]
            hit(w, e)
            key, v = poison(e)
            out = []
            for _ in range(2):                            # two ticks at the same moment
                hp = e.hp
                w._dot_tick(e, key, v)
                out.append(hp - e.hp)
            return out, w
        tick = drops([], 'poison3')[0][0]                 # the tick alone
        plain, _ = drops([])
        clock, w = drops(['poison.clock'])
        self.assertAlmostEqual(clock[1], tick, places=6)  # the second tick's graft is skipped
        self.assertAlmostEqual((clock[0] - tick) / (plain[0] - tick), 1.2, places=6)
        self.assertEqual(w.stats.get('poison.clock'), 1)
        self.assertEqual(w.stats.get('poison.clock.skipped'), 1)

    def test_contagious_end_up06(self):
        w = world(fx=['poison.contagious_end'])
        a, b = w.enemies[0], w.enemies[1]
        hit(w, a, 4)
        st = poison(a)[1]['stacks']
        w.kill(a, w.towers[0].root_ctx())
        self.assertEqual(poison(b)[1]['stacks'], max(1, st // 2))
        self.assertTrue(poison(b)[1].get('no_spread'))
        w.kill(b, w.towers[0].root_ctx())                 # the copy never spreads again
        self.assertEqual(w.stats.get('poison.contagious_end'), 1)

    def test_plague_up10(self):
        w = world(fx=['poison.plague'])
        a = w.enemies[1]
        hit(w, a, 3)
        st = poison(a)[1]['stacks']
        w.kill(a, w.towers[0].root_ctx())
        got = [e for e in w.enemies if e is not a and poison(e)[1] is not None]
        self.assertEqual(len(got), 2)
        self.assertTrue(all(poison(e)[1]['stacks'] == st for e in got))
        self.assertEqual(w.stats.get('poison.plague'), 2)
        # ticks ×0.8
        dm = {}
        for fx in ([], ['poison.plague']):
            w2 = world(fx=fx)
            e = w2.enemies[0]
            hit(w2, e)
            key, v = poison(e)
            hp = e.hp
            w2._dot_tick(e, key, v)
            dm[bool(fx)] = hp - e.hp
        self.assertAlmostEqual(dm[True] / dm[False], 0.8, places=6)


if __name__ == '__main__':
    unittest.main(verbosity=1)
