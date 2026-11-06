"""Shield classification is per delivery; shield breaks never create root events."""
from pathlib import Path
import sys
import unittest
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'rules/python'))
import resolver
import sim


def op(family, params, slots=None):
    return resolver.Op('shield-test', family, params, '', 1, 0, [], slots=slots or {})


class ShieldEvents(unittest.TestCase):
    def world(self, shield=10):
        w = sim.World([], hp=100, count=2)
        for i, e in enumerate(w.enemies):
            e.x = i * .25
            e.armor = 0
        w.enemies[0].shield = shield
        return w, w.enemies[0], sim.Ctx(0, {'left': 100})

    def damage(self, amount=15):
        return op('Damage', {'amount': amount, 'element': 'physical'})

    def test_break_blocks_all_statuses_in_same_delivery(self):
        for status in ['burn', 'poison', 'cold', 'stun', 'wet', 'blind', 'shred', 'slow', 'lit', 'bleed']:
            with self.subTest(status=status):
                w, e, c = self.world()
                # Deliberately omit status-specific params: blocked effects must not enter handlers.
                w.run_event([self.damage(), op('ApplyStatus', {'status': status})], e, e.x, c)
                self.assertEqual(e.hp, 95)
                self.assertFalse(e.st)
                self.assertEqual(w.stats['shield_breaks'], 1)
                self.assertEqual(c.budget['left'], 99)

    def test_break_blocks_status_grafts_and_force_move(self):
        w, e, c = self.world()
        status = op('ApplyStatus', {'status': 'wet', 'dur': 2}, {'apply': [self.damage(50)]})
        push = op('ForceMove', {'dist': 2}, {'push': [self.damage(50)]})
        w.run_event([self.damage(), status, push], e, e.x, c)
        self.assertEqual((e.hp, e.x), (95, 0))
        self.assertEqual(c.budget['left'], 99)

    def test_next_delivery_same_root_can_apply_status(self):
        w, e, c = self.world()
        w.run_event([self.damage()], e, e.x, c)
        w.run_event([op('ApplyStatus', {'status': 'wet', 'dur': 2})], e, e.x, c)
        self.assertTrue(e.has('wet'))
        self.assertEqual(w.stats['shield_breaks'], 1)

    def test_actual_damage_context_and_independent_chain_recipient(self):
        w, e, c = self.world()
        seen = []
        original = w.deal
        def record(target, amount, element, ctx, **kwargs):
            seen.append((target.id, ctx.hit_event, ctx.hit_target))
            original(target, amount, element, ctx, **kwargs)
        w.deal = record
        wet = op('ApplyStatus', {'status': 'wet', 'dur': 2})
        w.run_event([self.damage(), wet, op('ChainTransfer', {'hops': 1, 'power': 1})], e, e.x, c)
        self.assertEqual(seen, [(0, 'shield_hit', 0), (1, 'hp_hit', 1)])
        self.assertFalse(e.has('wet'))
        self.assertTrue(w.enemies[1].has('wet'))
        self.assertEqual(c.hit_event, '')

    def test_multiple_damage_ops_keep_shield_delivery(self):
        w, e, c = self.world()
        w.apply_payload([self.damage(10), self.damage(7), op('ApplyStatus', {'status': 'wet'})], e, c)
        self.assertEqual(e.hp, 93)
        self.assertFalse(e.st)
        self.assertEqual(w.stats['shield_breaks'], 1)

    def test_trailing_attachment_blocked(self):
        w, e, c = self.world()
        trail = op('CreateGroundField', {'delivery': 'event_position', 'tick_slot': 'trail', 'dur': 3, 'r': 1})
        w.run_event([self.damage(), trail], e, e.x, c)
        self.assertFalse(e.st)
        self.assertFalse(w.fields)

    def test_position_field_survives_shield_delivery(self):
        w, e, c = self.world()
        field = op('CreateGroundField', {'delivery': 'event_position', 'tick_slot': 'field',
                                       'kind': 'fire_field', 'dur': 3, 'r': 1})
        w.run_event([self.damage(), field], e, e.x, c)
        self.assertEqual(len(w.fields), 1)
        self.assertFalse(e.st)

    def test_pre_damage_status_blocked_without_changing_break_damage(self):
        w, e, c = self.world()
        w.run_event([op('ApplyStatus', {'status': 'shred'}), self.damage()], e, e.x, c)
        self.assertFalse(e.st)
        self.assertEqual(e.hp, 95)

    def test_killing_any_aura_source_refreshes_haste_immediately(self):
        w, e, c = self.world(0)
        e.kind = 'normal'  # Generic aura-bearing actor, not a mage-only rule.
        e.aura = {'type': 'haste', 'haste': .1, 'radius': 3}
        sim.enemy_auras.update_auras(w.enemies)
        self.assertAlmostEqual(w.enemies[1].haste, .1)
        w.kill(e, c)
        self.assertEqual(w.enemies[1].haste, 0)

    def test_unshielded_pre_damage_status_graft_still_runs(self):
        w, e, c = self.world(0)
        wet = op('ApplyStatus', {'status': 'wet', 'dur': 2}, {'apply': [self.damage(3)]})
        w.run_event([wet, self.damage(15)], e, e.x, c)
        self.assertTrue(e.has('wet'))
        self.assertEqual(e.hp, 82)


if __name__ == '__main__':
    unittest.main()
