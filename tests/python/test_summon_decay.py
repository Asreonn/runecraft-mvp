"""Durability lifecycle and captured Godot/Python runtime parity (not just compiler parity)."""
import copy
import json
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'rules/python'))
import golem_defense
import resolver
import sim
import summon_decay


class SummonDecayTests(unittest.TestCase):
    def fixture(self, kind, grade=3):
        w = sim.World([f'{kind}{grade}'], hp=1_000_000, count=1, tower_xs=[0.0])
        e = w.enemies[0]
        e.x, e.contact_dps = 0, 0
        t = w.towers[0]
        t.timer = 0
        t.update(0)
        self.assertIsNotNone(t.entity)
        return w, t, e

    def test_native_lifetime_and_respawn_all_grades(self):
        for kind in ('golem', 'hive'):
            for grade in range(1, 6):
                with self.subTest(kind=kind, grade=grade):
                    w, t, e = self.fixture(kind, grade)
                    unit = t.entity
                    life = t.summon.params['life']
                    self.assertNotIn('left', unit)
                    if kind == 'hive':
                        self.assertEqual(unit['max_hp'], 100)
                    e.alive = False
                    t.update(life)
                    self.assertIs(t.entity, unit)
                    self.assertAlmostEqual(unit['hp'] / unit['max_hp'], .375)
                    t.update(life * .6)
                    self.assertIsNone(t.entity)
                    self.assertEqual(unit['hp'], 0)
                    self.assertFalse(unit['alive'])
                    self.assertEqual(t.timer, 1.5)
                    if kind == 'hive':
                        self.assertEqual(t.beetles, [])
                    t.update(1.5)
                    self.assertIsNone(t.entity)
                    e.alive = True
                    t.update(0)
                    self.assertEqual(t.entity['hp'], unit['max_hp'])
                    t.entity['hp'] = 0
                    t.update(0)
                    t.update(1.49)
                    self.assertIsNone(t.entity)
                    t.update(.011)
                    self.assertIsNotNone(t.entity)

    def test_stopped_tower_still_wears_its_summon(self):
        for kind in ('golem', 'hive'):
            w, t, e = self.fixture(kind)
            unit = t.entity
            w.tower_stopped = lambda owner: True
            t.update(1)
            self.assertAlmostEqual(unit['hp'], unit['max_hp'] - unit['decay_per_s'])

    def test_enemy_damage_shares_pool_and_wear_bypasses_guard(self):
        w, t, e = self.fixture('golem')
        g = t.entity
        g['guard'] = dict(pct=1.0, until=100)
        e.contact_dps = 2
        t.update(1)
        self.assertAlmostEqual(g['hp'], g['max_hp'] - g['decay_per_s'])
        self.assertFalse(w.stats.get('golem.damaged', 0))
        g.pop('guard')
        before = g['hp']
        t.update(.1)
        skin = resolver.grade_stats(resolver.SPEC['runes']['golem'], 3)['armor']
        self.assertAlmostEqual(g['hp'], before - g['decay_per_s'] * .1 - .2 * (1 - skin))
        self.assertEqual(w.stats['golem.damaged'], 1)

    def test_passive_death_never_retaliates_or_punches(self):
        w = sim.World(['golem3{stone_skin:[poison2]}'], hp=1_000_000, count=1, tower_xs=[0])
        e = w.enemies[0]
        e.x = 0
        t = w.towers[0]
        t.timer = 0
        t.update(0)
        g = t.entity
        g['hp'] = g['decay_per_s'] * .05
        before = e.hp
        t.update(.1)
        self.assertIsNone(t.entity)
        self.assertFalse(e.has('poison'))
        self.assertEqual(e.hp, before)
        self.assertEqual(w.stats['golem.death'], 1)
        self.assertEqual(w.stats['golem.ended'], 1)

    def test_event_born_units_wear_out_and_do_not_respawn(self):
        for kind, ability in [('golem', 'golem_punch'), ('hive', 'beetle_bite')]:
            for pick in ('', ':' + ability):
                with self.subTest(kind=kind, pick=pick):
                    w = sim.World([f'fire3{{fire_hit:[{kind}3{pick}]}}'], count=1)
                    o = next(o for o in resolver._walk(w.towers[0].c.ops)
                             if o.family == ('SummonGolem' if kind == 'golem' else 'SummonHive'))
                    w.enemies[0].alive = False
                    for _ in range(2):
                        w.spawn_mini(o, None, 0, w.towers[0].root_ctx())
                    self.assertEqual(len(w.minis), 2, 'every host event still makes one unit')
                    unit = w.minis[0]
                    power = unit['power']
                    w.update_minis(o.params['life'])
                    self.assertNotIn('left', unit)
                    self.assertAlmostEqual(unit['hp'] / unit['max_hp'], .375)
                    self.assertEqual(unit['power'], power, 'pressure is unchanged')
                    children = list(unit['children'])
                    w.update_minis(o.params['life'] * .6)
                    self.assertFalse(w.minis)
                    self.assertFalse(unit['alive'])
                    self.assertFalse(unit['children'])
                    self.assertTrue(all(not b['pending_birth'] for b in children))
                    count = w.stats['unit.spawn.' + kind]
                    w.update_minis(100)
                    self.assertEqual(w.stats['unit.spawn.' + kind], count)

    def test_stretch_and_pool_are_data_driven_and_step_invariant(self):
        spec = copy.deepcopy(sim.SPEC)
        spec['summon_decay'].update(stretch=2.4, hive_hp=140)
        a, b = {}, {}
        summon_decay.start(a, spec, 10)
        summon_decay.start(b, spec, 10)
        summon_decay.step(a, 12)
        for _ in range(120):
            summon_decay.step(b, .1)
        self.assertEqual(a['max_hp'], 140)
        self.assertAlmostEqual(a['hp'], 70)
        self.assertAlmostEqual(a['hp'], b['hp'])
        summon_decay.step(a, 12)
        for _ in range(120):
            summon_decay.step(b, .1)
        self.assertEqual(a['hp'], 0)
        self.assertEqual(b['hp'], 0)

    def test_godot_runtime_parity(self):
        path = ROOT / 'tests/artifacts/summon_decay/runtime-parity.json'
        if not path.is_file():
            self.skipTest('run Godot --only summon_decay first to create runtime parity evidence')
        fixture = json.loads(path.read_text())
        self.assertEqual(fixture['spec'], sim.SPEC['summon_decay'])
        self.assertEqual(len(fixture['rows']), 15)
        for row in fixture['rows']:
            with self.subTest(row=row):
                kind, grade = row['kind'], row['grade']
                if row.get('mini'):
                    ability = 'golem_punch' if kind == 'golem' else 'beetle_bite'
                    pick = ':' + ability if row['picked'] else ''
                    w = sim.World([f'fire3{{fire_hit:[{kind}{grade}{pick}]}}'], count=1)
                    o = next(o for o in resolver._walk(w.towers[0].c.ops)
                             if o.family == ('SummonGolem' if kind == 'golem' else 'SummonHive'))
                    w.spawn_mini(o, None, 0, w.towers[0].root_ctx())
                    w.enemies[0].alive = False
                    unit = w.minis[0]
                    w.update_minis(row['elapsed'])
                else:
                    w, t, e = self.fixture(kind, grade)
                    unit = t.entity
                    if row.get('contact_s'):
                        e.contact_dps = 0
                        t.update(row['elapsed'] - row['contact_s'])
                        e.contact_dps = row['contact_dps']
                        t.update(row['contact_s'])
                    else:
                        e.alive = False
                        t.update(row['elapsed'])
                self.assertAlmostEqual(unit['max_hp'], row['max_hp'], places=7)
                self.assertAlmostEqual(unit['hp'], row['hp'], places=7)


if __name__ == '__main__':
    unittest.main(verbosity=2)
