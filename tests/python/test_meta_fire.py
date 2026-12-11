"""F7 Specialization — fire (burn) nodes UF01–UF05, UF07, UF09, UF10 (Python twin of tests/test_meta_fire.gd).
Rules live in rules/python/sim.py (burning / fire_hit_mult / heat_mark / burn_fx / fire_death) and scripts/combat.gd."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import sim

FX = {
    'burn.heat_mark': {'mark_s': 2.0, 'fire_hit': 1.10, 'per_target_cd_s': 4.0},
    'burn.ember_strike': {'hit': 1.15},
    'burn.keep_strongest': {},
    'burn.ash_trail': {'dur_s': 1.5, 'dps_frac': 0.30},
    'burn.first_ignition': {'dur': 1.40, 'fresh_s': 5.0},
    'burn.ash_crown': {'radius_tiles': 1.0, 'dur_s': 2.0, 'fire_taken': 1.10},
    'burn.flame_wave': {'ignites': 4, 'window_s': 3.0, 'trail_radius': 1.5, 'cd_s': 6.0},
    'burn.ash_legacy': {'radius_tiles': 1.0, 'dur_s': 2.0, 'dps_frac': 0.40, 'first_fire_hit': 0.80},
}


def world(recipes=('fire3',), fx=(), n=4, gap=0.4):
    w = sim.World(list(recipes), hp=1e6, count=n)
    for i, e in enumerate(w.enemies):
        e.x, e.base_speed = i * gap, 0.0
    w.spec_fx = {k: dict(FX[k]) for k in fx}
    return w


def hit(w, e, tower=0):
    t = w.towers[tower]
    w.run_event(t.hit_ops, e, e.x, t.root_ctx())


def burn(e):
    for k, v in e.st.items():
        ks = k if isinstance(k, str) else "|".join(str(x) for x in k)
        if ks.startswith('burn|'):
            return ks, v
    return None, None


class Fire(unittest.TestCase):
    def test_first_ignition_uf05(self):
        w0 = world()
        hit(w0, w0.enemies[0])
        w1 = world(fx=['burn.first_ignition'])
        hit(w1, w1.enemies[0])
        self.assertAlmostEqual(burn(w1.enemies[0])[1]['left'] / burn(w0.enemies[0])[1]['left'], 1.4, places=6)
        self.assertEqual(w1.stats.get('burn.first_ignition'), 1)
        w1.enemies[1].burn_seen = w1.t - 1.0          # burned 1 s ago: not fresh
        hit(w1, w1.enemies[1])
        self.assertEqual(w1.stats.get('burn.first_ignition'), 1)

    def test_ember_strike_uf02(self):
        out = {}
        for fx in ([], ['burn.ember_strike']):
            w = world(fx=fx)
            e = w.enemies[0]
            hit(w, e)
            w.advance(1.0, 0.25)
            left0 = burn(e)[1]['left']
            hp0 = e.hp
            hit(w, e)
            out[bool(fx)] = (hp0 - e.hp, burn(e)[1]['left'], left0, w.stats.get('burn.ember_strike', 0))
        base, ember = out[False], out[True]
        self.assertGreater(base[1], base[2])                  # normally the second hit refreshes the burn
        self.assertAlmostEqual(ember[1], ember[2], places=6)  # with UF02 it does not
        self.assertEqual(ember[3], 1)
        self.assertGreater(ember[0], base[0])                 # and the hit is stronger

    def test_keep_strongest_uf03(self):
        w = world(recipes=('fire5', 'fire3'), fx=['burn.keep_strongest'])
        e = w.enemies[0]
        hit(w, e, 0)
        hit(w, e, 1)
        self.assertEqual(sum(1 for k in e.st if str(k).startswith('burn|') or (not isinstance(k, str) and k[0] == 'burn')), 1)
        self.assertEqual(w.stats.get('burn.keep_strongest.kept'), 1)
        w = world(recipes=('fire5', 'fire3'), fx=['burn.keep_strongest'])
        e = w.enemies[0]
        hit(w, e, 1)
        hit(w, e, 0)
        self.assertEqual(w.stats.get('burn.keep_strongest.replaced'), 1)

    def test_ash_trail_uf04(self):
        w = world(fx=['burn.ash_trail'])
        f = sim.Field(1.0, 0.6, 0.01, [sim._dmg_op(10.0, 'fire', 'trail')], [], 0, 'fire_trail', 0, dur=1.0)
        w.add_field(f, 'test')
        w.step()
        ash = [x for x in w.fields if x.kind == 'ash']
        self.assertEqual(len(ash), 1)
        self.assertAlmostEqual(w.native_amount(ash[0]), 3.0, places=6)
        self.assertEqual(w.stats.get('burn.ash_trail'), 1)

    def test_ash_crown_uf07(self):
        w = world(fx=['burn.ash_crown'])
        a, b = w.enemies[0], w.enemies[1]
        hit(w, a)
        w.kill(a, w.towers[0].root_ctx())
        self.assertEqual(len([f for f in w.fields if f.kind == 'ash_crown']), 1)
        hp0 = b.hp
        w.deal(b, 100.0, 'fire', w.towers[0].root_ctx())
        self.assertAlmostEqual(hp0 - b.hp, 100.0 * 1.1 * (1.0 - b.effective_armor()), places=4)
        hit(w, b)
        w.kill(b, w.towers[0].root_ctx())                  # dies inside the crown: no second crown
        self.assertEqual(w.stats.get('burn.ash_crown'), 1)

    def test_flame_wave_uf09(self):
        w = world(fx=['burn.flame_wave'], n=5)
        for e in w.enemies[:4]:
            hit(w, e)
        self.assertEqual(w.stats.get('burn.flame_wave'), 1)
        # 2026-11-24: trails start at ignition, so the wide piece is already laid (flag set → consumed at once)
        self.assertTrue(w.wide_trail.get(w.towers[0].id) or w.stats.get('burn.flame_wave.trail', 0) >= 1)
        hit(w, w.enemies[4])                                  # cooldown: no second wave
        self.assertEqual(w.stats.get('burn.flame_wave'), 1)

    def test_ash_legacy_uf10(self):
        w = world(fx=['burn.ash_legacy'])
        a = w.enemies[0]
        hp0 = a.hp
        hit(w, a)
        first = hp0 - a.hp
        hp1 = a.hp
        hit(w, a)
        self.assertEqual(w.stats.get('burn.ash_legacy.opener'), 1)
        key, v = burn(a)
        c = w.towers[0].root_ctx()
        c.source_effect = key
        w.kill(a, c)
        ash = [f for f in w.fields if f.kind == 'ash']
        self.assertEqual(len(ash), 1)
        self.assertAlmostEqual(w.native_amount(ash[0]), float(v['dps']) * 0.4, places=6)

    def test_heat_mark_uf01(self):
        w = world(fx=['burn.heat_mark'])
        e = w.enemies[0]
        hit(w, e)
        w.add_field(sim.Field(e.x, 0.5, 5.0, [], [], 0, 'crater', 0, dur=5.0, next_tick=w.t), 'test')
        w.step()
        self.assertEqual(w.stats.get('burn.heat_mark'), 1)
        self.assertGreaterEqual(getattr(e, 'heat_mark_until', -1), w.t)
        hit(w, e)
        self.assertEqual(w.stats.get('burn.heat_mark.hit'), 1)


if __name__ == '__main__':
    unittest.main(verbosity=1)
