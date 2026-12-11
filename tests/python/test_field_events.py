"""Field lifecycle invariants and SUMMON-REWORK owner-fed single discharge."""
import copy
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import resolver
import sim


class FieldEvents(unittest.TestCase):
    def setUp(self):
        self._f_seq = 0

    def world(self, count=1):
        w = sim.World([], count=count)
        for e in w.enemies:
            e.x = 0
        return w

    def field(self, w, **kw):
        self._f_seq += 1
        uid = self._f_seq
        kind = kw.pop('kind', f'test_{uid}')
        source_uid = kw.pop('source_uid', f'uid_{uid}')
        f = sim.Field(0, 1, 10, [], [], 0, kind, 0, source_uid=source_uid, **kw)
        w.add_field(f, 'test')
        return f

    def damage(self):
        return sim._dmg_op(1, 'fire', 'transition')

    def test_independent_members_and_reasons(self):
        w = self.world()
        a, b = self.field(w), self.field(w)
        self.assertEqual(len(a.members), 1)
        w.move(w.enemies[0], 2, False)
        self.assertFalse(a.members)
        self.assertFalse(b.members)
        self.assertEqual([e['reason'] for e in w.field_events].count('walked_out'), 2)
        w.t = 2
        w.move(w.enemies[0], 2, True)
        w.move(w.enemies[0], 2, True)
        self.assertEqual([e['reason'] for e in w.field_events].count('pushed_out'), 2)
        self.assertEqual(len(w.field_events), 8)

    def test_reentry_suppresses_both_payloads(self):
        w = self.world()
        f = self.field(w, event_ops={'field_enter':[self.damage()], 'field_exit':[self.damage()]})
        e = w.enemies[0]
        w.move(e, 2, False)
        damage = w.stats['damage']
        w.move(e, 2, True)
        w.move(e, 2, True)
        self.assertEqual(w.stats['damage'], damage)
        w.t = 2
        w.move(e, -2, True)
        self.assertGreater(w.stats['damage'], damage)

    def test_terminal_cleanup_once(self):
        for reason in ('died','leaked','despawned'):
            w = self.world()
            f = self.field(w, event_ops={'field_exit':[self.damage()]})
            w.remove_enemy_from_fields(w.enemies[0], reason)
            w.remove_enemy_from_fields(w.enemies[0], reason)
            self.assertFalse(f.members)
            self.assertEqual([x['reason'] for x in w.field_events].count(reason), 1)
            self.assertEqual(w.stats['damage'], 0)
        for reason in ('field_expired','despawned','field_replaced'):
            w = self.world()
            f = self.field(w)
            w.remove_field(f, reason)
            w.remove_field(f, reason)
            self.assertFalse(f.members)
            self.assertEqual(len(w.field_events), 2)

    def test_batch_budget_and_generation(self):
        # Under vNext, events are never budget-blocked or generation-capped.
        w = self.world(6)
        f = self.field(w, event_ops={'field_enter':[self.damage()]})
        self.assertEqual(w.stats['applications'], 6)
        self.assertEqual(len(f.members), len(w.enemies))
        w = self.world()
        f = sim.Field(0, 1, 1, [], [], 0, 'test', 0,
                      event_ops={'field_enter':[self.damage()]})
        w.add_field(f, 'test')
        self.assertGreater(w.stats['damage'], 0)

    def test_dead_exit_can_propagate_only_when_opted_in(self):
        w = self.world(2)
        ops = resolver.compile_recipe('electric5').ops
        chain = next(o for o in ops if o.family == 'ChainTransfer')
        f = self.field(w, event_ops={'field_exit':[self.damage(), chain]},
                       event_meta={'field_exit':{'exit_reasons':['died'], 'allow_dead':True}})
        corpse, neighbour = w.enemies
        before = neighbour.hp
        corpse.alive = False
        w.remove_enemy_from_fields(corpse, 'died')
        self.assertEqual(corpse.hp, corpse.max_hp)
        self.assertLess(neighbour.hp, before)
        self.assertNotIn(corpse.id, f.members)

    def test_real_kill_leak_expiry_and_removed_actor_cleanup(self):
        w = self.world()
        e = w.enemies[0]
        f = self.field(w)
        w.kill(e, sim.Ctx(0, {'left':10}))
        self.assertFalse(f.members)
        self.assertFalse(f.reentry_until)
        self.assertEqual(w.field_event_counts['field_exit.died'], 1)
        w = self.world()
        e = w.enemies[0]
        e.x = 18
        f = sim.Field(18, 5, 10, [], [], 0, 'test', 0)
        w.add_field(f, 'test')
        w.step()
        self.assertTrue(e.leaked)
        self.assertFalse(f.members)
        self.assertFalse(f.reentry_until)
        w = self.world()
        f = self.field(w)
        f.left = w.dt
        w.step()
        self.assertNotIn(f, w.fields)
        self.assertEqual(w.field_event_counts['field_exit.field_expired'], 1)
        w = self.world()
        f = self.field(w)
        w.enemies.clear()
        w.sync_field(f)
        self.assertEqual(w.field_event_counts['field_exit.despawned'], 1)
        self.assertFalse(f.reentry_until)

    def test_caps_eviction_and_recursive_budget(self):
        # Under vNext, per-tower field caps are removed; lineage protects recursive fields.
        w = self.world()
        first = self.field(w)
        for _ in range(12):
            self.field(w)
        self.assertEqual(len(w.fields), 13)
        self.assertIn(first, w.fields)
        self.assertEqual(w.field_event_counts.get('field_exit.field_replaced', 0), 0)
        w = self.world()
        op = resolver.Op('recursive','CreateGroundField',
                          dict(r=1, dur=2, kind='recursive', native=[]), 'fire', 1, 0, [])
        op.slots['field_enter'] = [op]
        self.field(w, event_ops={'field_enter':[op]})
        self.assertEqual(w.stats['applications'], 2)
        self.assertEqual(len(w.fields), 2)

    def test_incoming_budget_slot_merge_and_departed_icd_cleanup(self):
        w = self.world()
        op = resolver.Op('field', 'CreateGroundField',
                         dict(r=1, dur=2, kind='test', native=[]), 'fire', 1, 0, [])
        op.slots = {'enter_a':[self.damage()], 'enter_b':[self.damage()]}
        op.slot_meta = {k:{'carrier':'field_enter'} for k in op.slots}
        w.make_field(0, op, sim.Ctx(0, {'left':0}))
        f = w.fields[0]
        self.assertEqual(len(f.event_ops['field_enter']), 2)
        self.assertAlmostEqual(w.stats['damage'], 1.8)
        w.move(w.enemies[0], 2, False)
        self.assertIn(0, f.reentry_until)
        w.t = 2
        w.sync_field(f)
        self.assertFalse(f.reentry_until)

    def test_movement_batch_uses_one_budget(self):
        w = self.world()
        for _ in range(6):
            self.field(w, event_ops={'field_exit':[self.damage()]})
        w.move(w.enemies[0], 2, False)
        self.assertEqual(w.stats['applications'], 6)
        w = self.world()
        self.field(w, event_ops={'field_exit':[self.damage()]})
        w.move(w.enemies[0], 2, True, sim.Ctx(0, {'left':0}))
        self.assertGreater(w.stats['damage'], 0)

    def test_duplicate_exit_aliases_filter_metadata_independently(self):
        for reason, expected in [('walked_out', 0.9), ('field_expired', 6.3)]:
            w = self.world()
            op = resolver.Op('field', 'CreateGroundField',
                             dict(r=1, dur=2, kind='test', native=[]), 'fire', 1, 0, [])
            op.slots = {'walk':[self.damage()], 'expire':[sim._dmg_op(7,'fire','expiry')]}
            op.slot_meta = {'walk':{'carrier':'field_exit', 'exit_reasons':['walked_out']},
                            'expire':{'carrier':'field_exit', 'exit_reasons':['field_expired']}}
            w.make_field(0, op, sim.Ctx(0, {'left':10}))
            f = w.fields[0]
            if reason == 'walked_out':
                w.move(w.enemies[0], 2, False)
            else:
                w.remove_field(f, reason)
            self.assertAlmostEqual(w.stats['damage'], expected)

    def test_field_charge_cap_is_one_shot_across_members(self):
        w = self.world(4)
        for e in w.enemies:
            e.x = 0
        op = resolver.Op('charged', 'CreateGroundField',
                         dict(r=.1, dur=10, kind='lava_pool', native=[],
                              field_charge_cap=3, merge_owner_cell=True), 'volcano', 5, 0, [])
        op.slots = {'field_enter':[self.damage()], 'field_exit':[self.damage()]}
        op.slot_meta = {carrier:{'carrier':carrier} for carrier in op.slots}
        w.make_field(0, op, sim.Ctx(0, {'left':10}))
        f = w.fields[0]
        damaged = [e for e in w.enemies if e.hp < e.max_hp]
        self.assertEqual(f.field_charge, 0)
        self.assertTrue(f.field_discharged)
        self.assertEqual(w.stats['field.discharge'], 1)
        self.assertEqual(len(damaged), 1)
        self.assertEqual(w.field_event_counts['field_enter'], 4)

    def test_owner_events_feed_once_and_field_children_cannot_feed(self):
        w = self.world()
        e = w.enemies[0]
        e.armor = 0
        f = self.field(w, field_charge_cap=3, merge_owner_cell=True)
        payload = [self.damage()]
        contact = sim.Ctx(valid_hit_uid='one.contact')
        w.run_event(payload, e, e.x, contact)
        w.run_event(payload, e, e.x, contact)
        w.run_event(payload, e, e.x, sim.Ctx(tower=999))
        self.assertEqual(f.field_charge, 1)
        w.run_event(payload, e, e.x, w.child_ctx(sim.Ctx(field_id=f.instance_id), 1, 1))
        self.assertEqual(f.field_charge, 1)
        f.event_ops['field_enter'] = payload
        w.run_event(payload, e, e.x, sim.Ctx())
        w.run_event(payload, e, e.x, sim.Ctx())
        self.assertEqual(f.field_charge, 3)
        self.assertTrue(f.field_discharged)
        self.assertEqual(w.stats['field.discharge'], 1)
        after = w.stats['damage_capped']
        w.run_event(payload, e, e.x, sim.Ctx())
        self.assertAlmostEqual(w.stats['damage_capped'] - after, 1)

    def test_owner_cell_merge_refreshes_without_resetting_charge(self):
        w = self.world()
        def field(uid, dur):
            op = resolver.Op(uid, 'CreateGroundField',
                             dict(r=.1, dur=dur, kind='lava_pool', native=[],
                                  field_charge_cap=3, merge_owner_cell=True), 'volcano', 5, 0, [])
            op.slots = {'field_enter':[]}
            op.slot_meta = {'field_enter':{'carrier':'field_enter'}}
            w.make_field(0, op, sim.Ctx(0, {'left':10}))
        field('pool_a', 2)
        f = w.fields[0]
        f.field_charge = 2
        f.left = 1
        field('pool_b', 20)
        self.assertEqual(len(w.fields), 1)
        self.assertEqual(f.left, 20)
        self.assertEqual(f.field_charge, 2)
        self.assertEqual(len(f.event_entries['field_enter']), 2)

    def test_push_only_classifies_the_moved_actor(self):
        w = self.world(2)
        f = self.field(w)
        other, pushed = w.enemies
        other.x = 3  # external position change is discovered by the regular field sweep
        w.move(pushed, 2, True)
        exits = [x for x in w.field_events if x['carrier']=='field_exit']
        self.assertEqual([(x['enemy'], x['reason']) for x in exits], [(pushed.id, 'pushed_out')])
        self.assertIn(other.id, f.members)
        w.sync_field(f)
        self.assertEqual(w.field_events[-1]['reason'], 'walked_out')
        self.assertEqual(w.field_events[-1]['enemy'], other.id)

    def test_future_burn_carrier_is_attached_to_born_trail(self):
        spec = copy.deepcopy(resolver.SPEC)
        spec['runes']['fire']['abilities'].append(dict(
            id='test_trail_enter', grade=3, tr='test', ops=['burn'],
            slot='field_enter', carrier='field_enter'))
        node = resolver.Node('fire',3, {'test_trail_enter':[resolver.Node('fire',1)]})
        compiled = resolver.compile_recipe(node, spec)
        burn = next(o for o in compiled.ops if o.params.get('status')=='burn')
        w = self.world()
        e = w.enemies[0]
        w.apply_status(e, burn, sim.Ctx(0, {'left':10}))
        # 2026-11-24 (user): a burning enemy leaves the trail unconditionally — the first piece is born at ignition
        self.assertEqual(len(w.fields), 1)
        f = w.fields[0]
        self.assertEqual(f.kind, 'fire_trail')
        self.assertIn('field_enter', f.event_entries)
        self.assertGreater(w.stats['damage'], 0)
        self.assertEqual(w.field_event_counts['field_enter'], 1)
        self.assertEqual(f.next_tick, 0.3)  # original trail tick schedule is unchanged

    def test_compiler_metadata_test_only_spec(self):
        spec = copy.deepcopy(resolver.SPEC)
        rune = spec['runes']['fire']
        field_key = 'test_field'
        rune['ops'][field_key] = dict(family='CreateGroundField', r=1, dur=2, kind='test', native=[])
        for event in ('field_enter','field_exit'):
            spec['carriers'].setdefault(event, copy.deepcopy(spec['carriers']['projectile_hit']))
            rune['abilities'].append(dict(id='test_'+event, grade=5, tr='test', ops=[field_key],
                slot=event, carrier=event, exit_reasons=['died'], allow_dead=True))
        node = resolver.Node('fire',5, {'test_field_enter':[resolver.Node('fire',1)],
                                     'test_field_exit':[resolver.Node('fire',1)]})
        compiled = resolver.compile_recipe(node,spec)
        f = next(o for o in compiled.ops if o.family=='CreateGroundField')
        self.assertEqual(set(f.slots) & {'field_enter','field_exit'}, {'field_enter','field_exit'})
        self.assertTrue(f.slot_meta['field_exit']['allow_dead'])
        self.assertEqual(f.slot_meta['field_exit']['exit_reasons'], ['died'])


if __name__ == '__main__':
    unittest.main()
