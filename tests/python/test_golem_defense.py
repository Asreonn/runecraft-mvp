"""Incoming golem damage, attacker credit, ICD, mini defense and wave curves."""
import copy
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import resolver
import sim
import golem_defense as defense
from enemy_scaling import scaled_stats


class GolemDefenseTests(unittest.TestCase):
    def fixture(self, recipe='golem3', count=2, **kwargs):
        w = sim.World([recipe], hp=1000000, count=count, tower_xs=[0.0], **kwargs)
        for i, e in enumerate(w.enemies):
            e.x = 0 if i == 0 else 2
            e.armor = 0
        t = w.towers[0]
        t.timer = 0
        t.update_golem(0)
        self.assertIsNotNone(t.entity)
        return w, t, t.entity

    def test_contact_and_distance_and_motion(self):
        w, t, g = self.fixture('golem1')
        defense.step(w, g, 1, 0)
        self.assertEqual(g['hp'], 59)
        self.assertEqual(w.enemies[0].x, 0)
        w.enemies[0].x = .501
        defense.step(w, g, 1, 0)
        self.assertEqual(g['hp'], 59)

    def test_stone_skin(self):
        w, t, g = self.fixture()
        defense.step(w, g, 1, 0)
        # vNext: Golem G3 armor is the spec value (0.15)
        skin = float(resolver.grade_stats(resolver.SPEC['runes']['golem'], 3)['armor'])
        self.assertAlmostEqual(g['hp'], 90.0 - (1.0 - skin))
        self.assertAlmostEqual(w.stats['golem.prevented'], skin)

    def test_frozen_stunned_dead_leaked(self):
        for field, value in [('frozen_until', 1), ('stun_until', 1), ('alive', False), ('leaked', True)]:
            with self.subTest(field=field):
                w, t, g = self.fixture()
                setattr(w.enemies[0], field, value)
                defense.step(w, g, 1, 0)
                self.assertEqual(g['hp'], g['max_hp'])

    def test_damaged_targets_attacker_and_offcarrier_icd(self):
        w, t, g = self.fixture('golem3{stone_skin:[poison4{poison_tick:[ice2]}]}')
        defense.step(w, g, .1, 0)
        self.assertTrue(w.enemies[0].has('poison'))
        self.assertFalse(w.enemies[1].has('poison'))
        self.assertEqual(w.stats['golem.defense_trigger'], 1)
        defense.step(w, g, .1, 0)
        # vNext: no off-carrier cooldown; the next event triggers again
        self.assertEqual(w.stats['golem.defense_trigger'], 2)
        w.t = 2.01
        defense.step(w, g, .1, 0)
        self.assertEqual(w.stats['golem.defense_trigger'], 3)
        w.tick_statuses(w.enemies[0], 1)
        self.assertTrue(w.enemies[0].has('slow'))

    def test_lethal_graft_attacker_only(self):
        w, t, g = self.fixture('golem2{stone_skin:[fire1:fire_hit]}')
        w.enemies[0].hp = 1
        defense.step(w, g, .1, 0)
        self.assertFalse(w.enemies[0].alive)
        self.assertEqual(w.enemies[1].hp, 1000000)

    def test_lethal_damage_still_retaliates_then_unsummons(self):
        w, t, g = self.fixture('golem3{stone_skin:[poison2]}')
        g['hp'] = .001
        t.update_golem(.1)
        self.assertIsNone(t.entity)
        self.assertEqual(t.timer, 1.5)
        self.assertFalse(g['alive'])
        self.assertTrue(w.enemies[0].has('poison'))
        self.assertEqual(w.stats['golem.death'], 1)

    def test_mini_hp_armor_reaction_and_death(self):
        # V4 (K-V4-09): Mode C prepares a Golem carrying its Stone Skin graft; Mode B (G1) summons it intact.
        recipe = 'fire3{fire_hit:[golem3=(golem3{stone_skin:[poison2]}):golem_punch]}'
        w = sim.World([recipe], count=1, hp=1000000)
        e = w.enemies[0]
        o = next(o for o in w.towers[0].c.ops if o.family == 'SummonGolem')
        w.spawn_mini(o, e, e.x, sim.Ctx(0, {'left': sim.UNLIMITED}, tower=0))
        m = w.minis[0]
        self.assertEqual(m['hp'], o.params['hp'])
        self.assertEqual(len(m['incoming']), 1)
        w.update_minis(.1)
        self.assertLess(m['hp'], m['max_hp'])
        self.assertTrue(e.has('poison'))
        m['hp'] = .001
        w.update_minis(.1)
        self.assertNotIn(m, w.minis)
        self.assertFalse(m['alive'])

    def test_picked_punch_is_mode_b_with_native_stone_skin(self):
        # V4 (K-V4-09): picking G1 golem_punch is Mode B (NATIVE_ATTACK), so Golem G3 brings its open G1-G3 kit including Stone Skin.
        c = resolver.compile_recipe('fire3{fire_hit:[golem3:golem_punch]}')
        o = next(o for o in c.ops if o.family == 'SummonGolem')
        self.assertEqual(len(o.slots.get('incoming', [])), 1)
        self.assertEqual(o.slots['incoming'][0].family, 'ModifyIncomingDamage')

    def test_same_node_icd_shared_between_two_golems(self):
        w, t, g = self.fixture('golem3{stone_skin:[poison2]}')
        other = copy.copy(g)
        defense.step(w, g, .1, 0)
        defense.step(w, other, .1, 0)
        # vNext: no node cooldown on reactions
        self.assertEqual(w.stats['golem.defense_trigger'], 2)

    def test_wave_table_map_scaling_and_proportional_durability(self):
        spec = resolver.SPEC
        skin = float(resolver.grade_stats(spec['runes']['golem'], 3)['armor'])
        for wave in [1, 5, 13, 23, 30]:
            for map_index in [1, 2, 3]:
                with self.subTest(wave=wave, map_index=map_index):
                    w, t, g = self.fixture(wave=wave, map_index=map_index)
                    scale = defense.hp_scale(spec, wave, map_index)
                    self.assertAlmostEqual(g['hp'], 90 * scale)
                    defense.step(w, g, 1, 0)
                    self.assertAlmostEqual(g['hp'] / g['max_hp'], 1 - (1.0 - skin) / 90)
        self.assertEqual(defense.hp_scale(spec), 1)
        self.assertGreater(defense.hp_scale(spec, 23, 2), defense.hp_scale(spec, 23, 1))

    def test_defense_carrier_minimum_icd_covers_fields(self):
        c = resolver.compile_recipe('golem3{stone_skin:[fire3:fire_trail]}')
        field = next(o for o in resolver._walk(c.ops) if o.family == 'CreateGroundField')
        self.assertNotIn('off_carrier', field.params)
        c = resolver.compile_recipe('ice3{freeze:[fire3:fire_trail]}')
        field = next(o for o in resolver._walk(c.ops) if o.family == 'CreateGroundField')
        self.assertNotIn('off_carrier', field.params)

    def test_finite_lifetime_without_contact(self):
        w, t, g = self.fixture()
        for e in w.enemies: e.x = 20
        w.t = 12
        t.update_golem(12)
        self.assertIsNone(t.entity)
        self.assertEqual(w.stats['golem.lifetime'], 12)


if __name__ == '__main__':
    unittest.main()
