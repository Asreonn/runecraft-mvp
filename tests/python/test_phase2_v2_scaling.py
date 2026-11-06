import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
from enemy_scaling import scaled_stats
import enemy_auras


def fixture():
    return dict(hp=2., speed=1., armor=.1, control_resist=.2, shield=1.5,
                aura=dict(radius=3., haste=.1), support=dict(period=4., heal_fraction=.1),
                scaling=dict(hp=dict(camp=.2, wave=.1, map=2.), shield=dict(camp=.1, wave=.2, map=3.),
                             speed=dict(camp=.1, wave=.2, map=1.2, cap=4.),
                             armor=dict(camp=.02, wave=.03, map=2., cap=.8),
                             control_resist=dict(camp=.1, wave=.05, map=1.5, cap=.7),
                             special=dict(aura=dict(haste=dict(camp=.5, cap=.2)),
                                          support=dict(period=dict(camp=-.2, min=1.), heal_fraction=dict(wave=.5)))))


class Scaling(unittest.TestCase):
    def test_all_axes(self):
        s = scaled_stats(fixture(), 100, {'waves': {'per_type_scaling': True}}, 8, 2)
        for key, expected in dict(hp=576., shield=1386., speed=1.848, armor=.36, control_resist=.6).items():
            self.assertAlmostEqual(s[key], expected, msg=key)
        self.assertAlmostEqual(s['aura']['haste'], .15)
        self.assertAlmostEqual(s['support']['period'], 3.2)
        self.assertAlmostEqual(s['support']['heal_fraction'], .2)

    def test_disabled_and_no_mutation(self):
        t = fixture()
        s = scaled_stats(t, 100, {}, 100, 10)
        self.assertEqual((s['hp'], s['shield'], s['speed'], s['armor']), (200., 300., 1., .1))
        s['support']['period'] = 0
        self.assertEqual(t['support']['period'], 4.)

    def test_caps_and_camp_length(self):
        t = fixture()
        t['scaling']['armor']['cap'] = 1.
        s = scaled_stats(t, 100, {'waves': {'scaling_mode': 'per_type', 'waves_per_camp': 3}}, 300, 20)
        self.assertEqual(s['armor'], .95)
        self.assertEqual(s['control_resist'], .7)
        self.assertEqual(s['speed'], 4.)
        self.assertEqual(s['support']['period'], 1.)
        self.assertEqual(s['aura']['haste'], .2)

    def test_bucket_boundaries_and_immediate_death(self):
        def actor(x, kind='normal', aura=None):
            return SimpleNamespace(x=x, kind=kind, alive=True, leaked=False, haste=0., aura=aura or {})
        a = actor(-.01, 'mage', dict(radius=3., haste=.1))
        b = actor(0., 'mage', dict(radius=3., haste=.2))
        near, outside, boss = actor(-3.01), actor(3.02), actor(0., 'boss')
        crowd = [a, b, near, outside, boss] + [actor(1000+i) for i in range(100)]
        enemy_auras.update_auras(crowd)
        self.assertAlmostEqual(near.haste, .1)
        self.assertEqual((outside.haste, boss.haste, a.haste, b.haste), (0., 0., 0., 0.))
        a.alive = False
        enemy_auras.on_mage_death(a, crowd)
        self.assertEqual(near.haste, 0.)


class RuntimeAura(unittest.TestCase):
    def test_step_acquires_and_leak_removes_aura(self):
        from sim import World, Enemy
        w=World(['fire1'],count=1)
        w.towers=[]
        ally=Enemy(1,0,100,100)
        mage=Enemy(2,0,100,100,kind='mage',aura={'radius':3,'haste':.1})
        w.enemies=[ally,mage]
        for _ in range(20):w.step()
        self.assertAlmostEqual(ally.haste,.1)
        mage.x=19
        w.step()
        self.assertTrue(mage.leaked)
        self.assertEqual(ally.haste,0)

if __name__ == '__main__':
    unittest.main()
