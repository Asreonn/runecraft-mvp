"""M06/M07: production event rules and delayed mini power, not pair-specific handlers."""
import copy
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
import resolver
import sim
import sim_geometry


def mini(recipe):
    return next(o for o in resolver._walk(resolver.compile_recipe(recipe).ops) if o.params.get('mini') or o.family == 'MeteorFall')


class MeteorGraft(unittest.TestCase):
    def test_impact_group_deduplicates_each_target_per_branch(self):
        for recipe, family in [('meteor3', 'SpawnFragments'),
                               ('meteor4', 'ExpandingRing'),
                               ('meteor5', 'MultiImpact'),
                               ('electric5{chain:[meteor5:meteor_shower]}', 'ScatteredImpacts')]:
            ops = [o for o in resolver._walk(resolver.compile_recipe(recipe).ops) if o.family == family]
            self.assertTrue(ops and all(o.params.get('impact_group') for o in ops), recipe)

        w = sim.World([], count=2, hp=1_000_000)
        payload = [sim._dmg_op(10, 'impact', 'test')]
        first, second = w.enemies
        first.x, second.x = 0, 1
        ctx = sim.Ctx(impact_group_uid='meteor.shrapnel', impact_group_seen=set())
        op = resolver.Op('rain', 'ScatteredImpacts', {}, 'meteor', 5, 0, [])
        deferred = []
        def land(target, group, carry=payload, native=()):
            sim_geometry._deliver_hit(w, deferred, op, 'scatter', carry, [], list(native), target, group, group)
        land(first, ctx)
        first_damage = w.stats['damage_capped']
        child = w.child_ctx(ctx, 1, 1.0)
        land(first, child)
        self.assertEqual(w.stats['damage_capped'], first_damage)
        land(second, child)
        self.assertEqual(w.stats['impact_group.delivery'], 2)
        self.assertEqual(w.stats['impact_group.duplicate'], 1)
        next_branch = sim.Ctx(impact_group_uid='meteor.after_ring', impact_group_seen=set())
        land(first, next_branch)
        self.assertEqual(w.stats['impact_group.delivery'], 3)
        slow = next(o for o in resolver.compile_recipe('ice2').ops if o.family == 'ApplyStatus')
        slow.slots['apply'] = payload
        nested_group = sim.Ctx(impact_group_uid='meteor.nested', impact_group_seen=set())
        before = w.stats['damage_capped']
        land(first, nested_group, [slow], payload)
        once = w.stats['damage_capped']
        land(first, nested_group, [slow], payload)
        self.assertAlmostEqual(once - before, first_damage * 2)
        self.assertEqual(w.stats['damage_capped'], once)

    def test_scheduled_rain_rejects_overlap_before_damage(self):
        w = sim.World([], count=1, hp=1_000_000)
        e = w.enemies[0]
        e.x = 0
        e.armor = 0
        rain = resolver.Op('rain', 'ScatteredImpacts', dict(n=3, spread=0, r=.5, delay=.1,
                           stagger_s=.1, frac=1, impact_group=True), 'meteor', 5, 0, [])
        w.propagate(rain, [sim._dmg_op(10, 'impact', 'raincarry')], e, e.x, sim.Ctx())
        for _, _, callback in sorted(w.timers):
            callback()
        self.assertAlmostEqual(w.stats['damage_capped'], 10)
        self.assertEqual(w.stats['impact_group.delivery'], 1)
        self.assertEqual(w.stats['impact_group.duplicate'], 2)

    def test_base_ops_unchanged_for_every_rune_and_grade(self):
        historical = copy.deepcopy(resolver.SPEC)
        historical['coefficients']['graft_event_power']['mode'] = 'instant_damage'
        for rid in resolver.SPEC['runes']:
            for grade in range(1, 6):
                text = f'{rid}{grade}'
                self.assertEqual(resolver.compile_recipe(text).to_json(),
                                 resolver.compile_recipe(text, historical).to_json())

    def test_all_donor_families_use_the_event_weight(self):
        # Under vNext, every donor grafted onto an event carries trigger pressure and scales by m.
        for rid, rune in resolver.SPEC['runes'].items():
            for ab in rune['abilities']:
                text = f'electric5{{chain:[{rid}5:{ab["id"]}]}}'
                c = resolver.compile_recipe(text)
                self.assertFalse(c.rejected, f'{text} rejected')
                chain = next(o for o in c.ops if o.family == 'ChainTransfer')
                jump_ops = chain.slots['jump']
                self.assertTrue(jump_ops, f'No jump ops for {text}')
                for op in resolver._walk(jump_ops):
                    if 'pressure' in op.params:
                        p = op.params['pressure']
                        self.assertGreater(p['m'], 0)
                        self.assertLessEqual(p['m'], 1.0)

    def test_meteor_on_every_bounce_of_one_attack(self):
        # Under vNext: every bounce of ChainTransfer drops a real meteor per event (no width decay, no ICD).
        w = sim.World(['electric5{chain:[meteor3:meteor_strike]}'], hp=1e8, count=6)
        # timers fire at once without moving anyone: standing targets (a meteor leads a moving one)
        for i, e in enumerate(w.enemies): e.x = i * .4; e.base_speed = 0.0
        w.run_event(w.towers[0].hit_ops, w.enemies[0], 0, w.towers[0].root_ctx())
        self.assertEqual(sum(w.stats['hops'].values()), 5)
        self.assertEqual(w.stats['meteor.graft.scheduled'], 5)
        for _, _, fn in list(w.timers): fn()
        self.assertEqual(w.stats['meteor.graft.impact'], 5)
        self.assertFalse(w.icd)
        w.run_event(w.towers[0].hit_ops, w.enemies[0], 0, w.towers[0].root_ctx())
        self.assertEqual(w.stats['meteor.graft.scheduled'], 10)

    def test_exhausted_budget_never_spawns_or_consumes_icd(self):
        for rid, ab in [('meteor', 'meteor_strike'), ('volcano', 'lava_blob'), ('golem', 'golem_punch'), ('hive', 'beetle_bite')]:
            w = sim.World([f'fire3{{fire_hit:[{rid}3:{ab}]}}'], count=1)
            ctx = w.towers[0].root_ctx()
            w.run_event(w.towers[0].hit_ops, w.enemies[0], 0, ctx)
            self.assertFalse(w.icd)
            self.assertEqual(w.stats.get('unit_attacks_budget_blocked', 0), 0)

    def test_delayed_meteor_keeps_event_power(self):
        totals = []
        for power in [1.0, .2]:
            w = sim.World(['fire3{fire_hit:[meteor3:meteor_strike]}'], count=1, hp=1e6)
            w.enemies[0].base_speed = 0.0   # timers fire at once: a standing target
            ctx = w.towers[0].root_ctx(); ctx.power = power
            w.run_event(w.towers[0].hit_ops, w.enemies[0], 0, ctx)
            d0 = w.stats['damage_capped']
            for _, _, fn in list(w.timers): fn()
            totals.append(w.stats['damage_capped'] - d0)
        self.assertGreater(totals[0], 0)
        self.assertAlmostEqual(totals[1], totals[0] * .2)

    def test_standing_donors_keep_event_power(self):
        for rid, ab in [('volcano', 'lava_blob'), ('golem', 'golem_punch'), ('hive', 'beetle_bite')]:
            text = f'fire3{{fire_hit:[{rid}3:{ab}]}}'
            w = sim.World([text], count=1)
            ctx = w.towers[0].root_ctx(); ctx.power = .23
            w.spawn_mini(mini(text), w.enemies[0], 0, ctx)
            self.assertEqual(w.minis[0]['power'], .23)
            self.assertEqual(w.mini_ctx(0, w.minis[0]['power']).power, .23)

    def test_quota_rejection_keeps_cooldown_and_graft_credit_available(self):
        text = 'fire3{fire_hit:[volcano3:lava_blob]}'
        w = sim.World([text], count=1, artifacts=['L03'])
        w.pending_meteors[0] = 24
        ctx = w.towers[0].root_ctx()
        w.run_event([mini(text)], w.enemies[0], 0, ctx)
        self.assertEqual(w.stats.get('mini.blocked_quota'), 1)
        self.assertFalse(w.icd)
        self.assertFalse(w.stats.get('summons'))
        w.pending_meteors[0] = 0
        w.run_event([mini(text)], w.enemies[0], 0, w.towers[0].root_ctx())
        self.assertEqual(w.stats['summons']['mini_volcano'], 3)

    def test_targetless_summon_uses_one_application(self):
        text = 'fire3{fire_hit:[meteor3:meteor_strike]}'
        w = sim.World([text], count=1)
        ctx = w.towers[0].root_ctx()
        w.run_event(w.towers[0].hit_ops, w.enemies[0], 0, ctx)
        self.assertEqual(ctx.budget['left'], sim.UNLIMITED - 1)

    def test_generation_and_missing_target_stop_the_parent_chain(self):
        text = 'electric5{chain:[meteor3:meteor_strike]}'
        w = sim.World([text], count=6, hp=1e8)
        chain = next(o for o in w.towers[0].hit_ops if o.family == 'ChainTransfer')
        ctx = w.towers[0].root_ctx()
        ctx.lineage.add(str(chain.uid))
        w.run_event(w.towers[0].hit_ops, w.enemies[0], 0, ctx)
        self.assertFalse(w.stats.get('hops'))
        self.assertEqual(w.stats.get('lineage.blocked'), 1)
        w = sim.World([text], count=1, hp=1e8)
        w.run_event(w.towers[0].hit_ops, w.enemies[0], 0, w.towers[0].root_ctx())
        self.assertFalse(w.stats.get('hops'))
        self.assertFalse(w.stats.get('meteor.graft.scheduled'))

    def test_owner_removal_cancels_inflight_meteor(self):
        text = 'fire3{fire_hit:[meteor3:meteor_strike]}'
        w = sim.World([text], count=1)
        w.run_event(w.towers[0].hit_ops, w.enemies[0], 0, w.towers[0].root_ctx())
        w.clear_mini_owner(0)
        for _, _, fn in list(w.timers): fn()
        self.assertEqual(w.stats.get('meteor.graft.cancelled'), 1)
        self.assertIsNone(w.stats.get('meteor.graft.impact'))

    def test_empty_landing_is_a_miss_not_a_rejected_trigger(self):
        text = 'fire3{fire_hit:[meteor3:meteor_strike]}'
        w = sim.World([text], count=1)
        w.run_event(w.towers[0].hit_ops, w.enemies[0], 0, w.towers[0].root_ctx())
        d0 = w.stats['damage_capped']
        w.enemies[0].alive = False
        for _, _, fn in list(w.timers): fn()
        self.assertEqual(w.stats.get('meteor.graft.miss'), 1)
        self.assertIsNone(w.stats.get('meteor.graft.impact'))
        self.assertEqual(w.stats['damage_capped'] - d0, 0)


if __name__ == '__main__':
    unittest.main()
